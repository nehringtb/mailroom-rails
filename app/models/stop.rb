class Stop < ApplicationRecord
  UNASSIGNED_NAME = "unassigned".freeze

  belongs_to :route, optional: true
  has_many :people, dependent: :nullify
  has_many :packages, dependent: :restrict_with_error

  validates :name, presence: true, uniqueness: { case_sensitive: false }
  validates :route_order, numericality: { only_integer: true, greater_than_or_equal_to: 0 }

  scope :active, -> { where(active: true) }
  scope :ordered, -> { order(:name) }
  scope :unrouted, -> { where(route_id: nil) }

  # Default stop for faculty/staff with no known stop (stop 1 in the original app).
  def self.unassigned
    find_or_create_by!(name: UNASSIGNED_NAME)
  end

  # Where newly imported students are delivered (the original used the first "Student" stop).
  def self.student_default
    active.where(student: true).order(:id).first
  end
end
