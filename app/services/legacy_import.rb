require "sqlite3"

# One-off migration from the Java app's SQLite database.
#
# Passwords can't be carried over (the old app stored a Java hashCode, not a
# real password hash), so every imported account gets a random password and
# an admin has to set a new one under Admin → Accounts.
class LegacyImport
  BATCH = 1000

  def initialize(path, out: $stdout)
    @db = SQLite3::Database.new(path, readonly: true, results_as_hash: true)
    @out = out
    @now = Time.current
  end

  def call
    ActiveRecord::Base.transaction do
      import_routes
      import_stops
      import_couriers
      import_users
      import_people
      import_packages
    end
  end

  private

  def rows(table) = @db.execute("SELECT * FROM \"#{table}\"")

  def bool(value)
    ActiveModel::Type::Boolean.new.cast(value) || false
  end

  def date(value)
    s = value.to_s.strip
    return nil if s.empty?
    Date.iso8601(s)
  rescue Date::Error
    Date.strptime(s, "%m/%d/%y") rescue nil
  end

  def find_named(model, name)
    model.where("lower(name) = ?", name.to_s.strip.downcase).first
  end

  def import_routes
    @routes = {}
    rows("Route").each do |r|
      next if r["Name"].to_s.strip.casecmp?("unassigned") # unassigned = no route here
      @routes[r["route_id"]] = (find_named(Route, r["Name"]) || Route.create!(name: r["Name"].strip)).id
    end
    @out.puts "Routes: #{@routes.size}"
  end

  def import_stops
    @stops = {}
    seen = Set.new
    rows("Stop").each do |r|
      stop = find_named(Stop, r["Name"])
      if stop && seen.include?(stop.id) # same name twice in the old data: merge into the first
        @stops[r["stop_id"]] = stop.id
        next
      end
      stop ||= Stop.new(name: r["Name"].to_s.strip)
      stop.update!(route_id: @routes[r["route_id"]], route_order: r["route_order"].to_i,
                   active: bool(r["Is_Used"]), student: bool(r["Student"]))
      @stops[r["stop_id"]] = stop.id
      seen << stop.id
    end
    @unassigned_id = Stop.unassigned.id
    @out.puts "Stops: #{@stops.size}"
  end

  def import_couriers
    @couriers = {}
    rows("Courier").each do |r|
      courier = find_named(Courier, r["Name"]) || Courier.new(name: r["Name"].to_s.strip)
      courier.update!(active: bool(r["Is_used"])) unless @couriers.value?(courier.id)
      @couriers[r["courier_id"]] = courier.id
    end
    @unknown_courier_id = Courier.find_or_create_by!(name: "Unknown").id
    @out.puts "Carriers: #{@couriers.size}"
  end

  def import_users
    @users = {}
    imported = []
    rows("User").each do |r|
      username = r["User_Name"].to_s.strip.downcase
      next if username.empty?
      user = User.find_by(username: username)
      unless user
        user = User.create!(username: username, first_name: r["First_Name"].presence || username,
                            last_name: r["Last_Name"].presence || "-", password: SecureRandom.base58(24),
                            admin: bool(r["Admin"]), active: r["Active"].nil? || bool(r["Active"]))
        imported << username
      end
      @users[r["user_id"]] = user.id
    end
    @out.puts "Accounts: #{imported.size} imported. They need new passwords (Admin → Accounts): #{imported.join(", ")}" if imported.any?
  end

  def import_people
    @people = 0
    skipped = 0
    rows("Person").each_slice(BATCH) do |batch|
      records = batch.filter_map do |r|
        if r["First_Name"].blank? || r["Last_Name"].blank?
          skipped += 1
          next
        end
        { first_name: r["First_Name"].strip, last_name: r["Last_Name"].strip, email: r["ASU_Email"].to_s.strip.downcase.presence,
          id_number: r["ID_Number"].to_s.strip.presence, box_number: r["Number"].to_s.strip.presence,
          stop_id: @stops[r["stop_id"]], forward_address: r["Forward_Address"].presence,
          created_at: @now, updated_at: @now }
      end
      Person.insert_all!(records) if records.any?
      @people += records.size
    end
    @out.puts "People: #{@people}#{" (#{skipped} skipped: missing a name)" if skipped > 0}"
  end

  def import_packages
    count = 0
    skipped = 0
    rows("Package").each_slice(BATCH) do |batch|
      records = batch.filter_map do |r|
        received = date(r["Date"])
        if r["Tracking_Number"].blank? || received.nil?
          skipped += 1
          next
        end
        picked_up = bool(r["Picked_Up"])
        { tracking_number: r["Tracking_Number"].strip, received_on: received, email: r["ASU_Email"].presence,
          first_name: r["First_Name"].presence || Package::DEPARTMENT, last_name: r["Last_Name"].presence || Package::DEPARTMENT,
          box_number: r["Box_Number"].presence, at_stop: bool(r["At_Stop"]) || picked_up, picked_up: picked_up,
          picked_up_on: picked_up ? date(r["Pick_Up_Date"]) : nil, returned: bool(r["Returned"]),
          stop_id: @stops.fetch(r["stop_id"], @unassigned_id), courier_id: @couriers.fetch(r["courier_id"], @unknown_courier_id),
          processor_id: @users[r["processor"]], created_at: @now, updated_at: @now }
      end
      Package.insert_all!(records) if records.any?
      count += records.size
    end
    @out.puts "Packages: #{count}#{" (#{skipped} skipped: no tracking number or date)" if skipped > 0}"
  end
end
