# Reference data from the original setup.sql, plus a first admin account.
# Safe to run more than once.

STOPS = [
  [ "AAO", false ],
  [ "Academic Affairs", false ],
  [ "Admissions", false ],
  [ "AITC", false ],
  [ "Alumni/Foundation", false ],
  [ "Art", false ],
  [ "AS&F", false ],
  [ "Bookstore", false ],
  [ "Business Office", false ],
  [ "Community Partnership", false ],
  [ "Computing Services", false ],
  [ "Counseling & Career", false ],
  [ "Counselor Education", false ],
  [ "EEO", false ],
  [ "English/ Communication", false ],
  [ "Enrollment", false ],
  [ "Extended Studies", false ],
  [ "Facilities Office", false ],
  [ "Facilities Warehouse", false ],
  [ "Finance/ Administration", false ],
  [ "Financial Aid", false ],
  [ "Gingerbread House", false ],
  [ "Graduate School", false ],
  [ "HGPPSL", false ],
  [ "Hold for Pickup", false ],
  [ "Housing", false ],
  [ "HPPE", false ],
  [ "Human Resources", false ],
  [ "Institutional Research", false ],
  [ "Library", false ],
  [ "Museum", false ],
  [ "Music", false ],
  [ "Nursing", false ],
  [ "One Stop", false ],
  [ "Payroll", false ],
  [ "Plachy", false ],
  [ "Police Department", false ],
  [ "President", false ],
  [ "Print Shop", false ],
  [ "Purchasing", false ],
  [ "Radio Station", false ],
  [ "Records", false ],
  [ "REX", false ],
  [ "School of Business", false ],
  [ "SMT", false ],
  [ "SODEXO", false ],
  [ "Student Affairs", false ],
  [ "Student Life", false ],
  [ "SUB Office", false ],
  [ "SUB Mailroom", true ],
  [ "SVP Enrollment Manager", false ],
  [ "Teacher Education", false ],
  [ "Theatre", false ],
  [ "Title V", false ],
  [ "Upward Bound", false ]
].freeze

COURIERS = [
  "Unknown", "Bill Clarke Truck Lines", "CWX Con-Way Western", "DHL", "FedEx Express", "FedEx Freight",
  "FedEx Ground", "Gobins", "UPS", "USPS Mail", "XPEDX"
].freeze

Stop.unassigned
STOPS.each do |name, student|
  Stop.find_or_create_by!(name: name) { |s| s.student = student }
end
COURIERS.each { |name| Courier.find_or_create_by!(name: name) }

unless User.exists?(admin: true)
  password = ENV["ADMIN_PASSWORD"].presence || (Rails.env.production? ? SecureRandom.base58(16) : "changeme123")
  User.create!(username: ENV.fetch("ADMIN_USERNAME", "admin"), first_name: "Mailroom", last_name: "Admin",
               password: password, admin: true)
  puts "Created admin account '#{ENV.fetch("ADMIN_USERNAME", "admin")}' with password: #{password}"
  puts "Log in and change it under Admin → Accounts."
end
