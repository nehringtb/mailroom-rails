class User < ApplicationRecord
  has_secure_password
  has_many :processed_packages, class_name: "Package", foreign_key: :processor_id, inverse_of: :processor

  normalizes :username, with: ->(u) { u.strip.downcase }

  validates :username, presence: true, uniqueness: true
  validates :first_name, :last_name, presence: true
  validates :password, length: { minimum: 8 }, allow_nil: true

  scope :active, -> { where(active: true) }
  scope :ordered, -> { order(:last_name, :first_name) }

  def full_name = "#{first_name} #{last_name}"
end
