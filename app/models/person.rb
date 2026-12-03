class Person < ApplicationRecord
  belongs_to :stop, optional: true
  has_many :packages, dependent: :nullify

  normalizes :email, with: ->(e) { e.strip.downcase.presence }
  normalizes :first_name, :last_name, :box_number, :id_number, with: ->(v) { v.strip }

  validates :first_name, :last_name, presence: true

  scope :ordered, -> { order(:last_name, :first_name) }
  scope :students, -> { where("email LIKE ?", "%@#{student_email_domain}") }
  scope :faculty_and_staff, -> { where.not(id: students) }

  def self.student_email_domain
    Rails.configuration.x.mailroom.student_email_domain
  end

  # Name lookup used by "Auto Fill" on the scan screen (case-insensitive "contains").
  def self.lookup(first_name, last_name)
    scope = all
    scope = scope.where("first_name LIKE ?", "%#{sanitize_sql_like(first_name.strip)}%") if first_name.present?
    scope = scope.where("last_name LIKE ?", "%#{sanitize_sql_like(last_name.strip)}%") if last_name.present?
    scope
  end

  def student?
    email.present? && email.end_with?("@#{self.class.student_email_domain}")
  end

  def full_name = "#{first_name} #{last_name}"
end
