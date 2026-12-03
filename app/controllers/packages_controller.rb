class PackagesController < ApplicationController
  RESULT_LIMIT = 500

  before_action :set_package, only: %i[show edit update mark_returned]

  # The mail desk: open packages, filterable by stop/status, with search.
  # Ticking "At stop" / "Picked up" and saving updates them in bulk.
  def index
    @filters = filter_params
    scope = Package.search(@filters).includes(:stop, :courier)
    scope = @filters[:stop_id].present? ? scope.by_name : scope.newest_first
    @total = scope.count
    @packages = scope.limit(RESULT_LIMIT)
  end

  def show
  end

  # Scan screen. Courier and date stay selected between scans.
  def new
    @package = Package.new(
      received_on: params[:received_on].presence || Date.current,
      courier_id: params[:courier_id].presence || Courier.find_by(name: "Unknown")&.id,
      stop: Stop.unassigned
    )
    load_recent_scans
  end

  def create
    @package = Package.new(package_params.except(:person_id))
    @package.processor = current_user
    person = Person.find_by(id: package_params[:person_id]) if package_params[:person_id].present?

    saved = Package.transaction do
      @package.person = record_recipient(person)
      @package.email = @package.person&.email
      @package.save || raise(ActiveRecord::Rollback)
    end

    if saved
      redirect_to new_package_path(courier_id: @package.courier_id, received_on: @package.received_on),
                  notice: "Saved #{@package.tracking_number} for #{@package.recipient_name} (#{@package.stop.name})."
    else
      load_recent_scans
      render :new, status: :unprocessable_entity
    end
  end

  def edit
  end

  def update
    if @package.update(package_params.except(:person_id))
      redirect_to @package, notice: "Package updated."
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def mark_returned
    @package.update!(returned: true)
    redirect_to @package, notice: "Package marked as returned to sender."
  end

  def bulk_update
    changes = params.fetch(:packages, {}).to_unsafe_h.keys.index_with do |id|
      params[:packages].fetch(id).permit(:at_stop, :picked_up).to_h
    end
    updated = 0
    Package.transaction do
      Package.where(id: changes.keys).find_each do |package|
        attrs = changes[package.id.to_s]
        attrs["at_stop"] = "1" if attrs["picked_up"] == "1"
        package.assign_attributes(attrs)
        next unless package.changed?
        package.save!
        updated += 1
      end
    end
    redirect_back fallback_location: packages_path, notice: "Updated #{updated} #{"package".pluralize(updated)}."
  end

  private

  def set_package
    @package = Package.find(params[:id])
  end

  def package_params
    params.expect(package: %i[tracking_number first_name last_name box_number stop_id courier_id received_on person_id])
  end

  def filter_params
    params.permit(:q, :status, :stop_id, :courier_id, :tracking_number, :first_name, :last_name,
                  :box_number, :received_from, :received_to).to_h.symbolize_keys
  end

  # Mirrors the original scan screen: an auto-filled person gets their stop
  # updated; a new name is remembered for next time (departments are not).
  def record_recipient(person)
    if person
      person.update!(stop: @package.stop, box_number: @package.box_number.presence || person.box_number)
      person
    elsif @package.first_name.present? && @package.first_name != Package::DEPARTMENT
      Person.create!(first_name: @package.first_name, last_name: @package.last_name,
                     box_number: @package.box_number, stop: @package.stop)
    end
  end

  def load_recent_scans
    @recent = current_user.processed_packages.where(created_at: Date.current.all_day)
                          .includes(:stop, :courier).order(id: :desc).limit(15)
  end
end
