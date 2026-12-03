class Package < ApplicationRecord
  DEPARTMENT = "DEPARTMENT".freeze
  STATUSES = {
    "open" => "Not picked up",
    "awaiting" => "Awaiting delivery to stop",
    "at_stop" => "At stop, not picked up",
    "picked_up" => "Picked up",
    "returned" => "Returned to sender",
    "all" => "All"
  }.freeze

  belongs_to :stop
  belongs_to :courier
  belongs_to :processor, class_name: "User", optional: true
  belongs_to :person, optional: true

  normalizes :tracking_number, with: ->(t) { t.strip }

  before_validation :default_department_names
  before_save :stamp_pick_up_date

  validates :tracking_number, presence: true, length: { minimum: 4 }
  validates :first_name, :last_name, :received_on, presence: true
  validate :tracking_number_not_already_open, if: :tracking_number_changed?

  scope :outstanding, -> { where(picked_up: false, returned: false) }
  scope :awaiting_delivery, -> { outstanding.where(at_stop: false) }
  scope :waiting_at_stop, -> { outstanding.where(at_stop: true) }
  scope :newest_first, -> { order(received_on: :desc, id: :desc) }
  scope :by_name, -> { order(:last_name, :first_name) }

  def self.with_status(status)
    case status
    when "awaiting" then awaiting_delivery
    when "at_stop" then waiting_at_stop
    when "picked_up" then where(picked_up: true)
    when "returned" then where(returned: true)
    when "all" then all
    else outstanding
    end
  end

  # Filters from the search screen; blank values are ignored and the rest are combined.
  def self.search(filters)
    f = filters.to_h.symbolize_keys
    scope = with_status(f[:status].presence || "open")
    if f[:q].present?
      term = "%#{sanitize_sql_like(f[:q].strip)}%"
      scope = scope.where(
        "tracking_number LIKE :t OR first_name LIKE :t OR last_name LIKE :t OR email LIKE :t OR box_number LIKE :t", t: term
      )
    end
    %i[tracking_number first_name last_name box_number].each do |field|
      scope = scope.where("#{field} LIKE ?", "%#{sanitize_sql_like(f[field].strip)}%") if f[field].present?
    end
    scope = scope.where(stop_id: f[:stop_id]) if f[:stop_id].present?
    scope = scope.where(courier_id: f[:courier_id]) if f[:courier_id].present?
    scope = scope.where(received_on: f[:received_from]..) if f[:received_from].present?
    scope = scope.where(received_on: ..f[:received_to]) if f[:received_to].present?
    scope
  end

  def tracking_last4 = tracking_number.to_s.last(4)
  def recipient_name = "#{last_name}, #{first_name}"

  def status_label
    if returned? then "Returned"
    elsif picked_up? then "Picked up"
    elsif at_stop? then "At stop"
    else "Awaiting delivery"
    end
  end

  private

  def default_department_names
    if first_name.blank? && last_name.blank?
      self.first_name = DEPARTMENT
      self.last_name = DEPARTMENT
    end
  end

  def stamp_pick_up_date
    return unless will_save_change_to_picked_up?
    self.picked_up_on = picked_up? ? (picked_up_on || Date.current) : nil
  end

  def tracking_number_not_already_open
    return if tracking_number.blank?
    if Package.outstanding.where(tracking_number: tracking_number).where.not(id: id).exists?
      errors.add(:tracking_number, "is already associated with a package that has not been picked up")
    end
  end
end
