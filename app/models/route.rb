class Route < ApplicationRecord
  has_many :stops, -> { order(:route_order, :name) }, dependent: :nullify, inverse_of: :route

  validates :name, presence: true, uniqueness: { case_sensitive: false }

  scope :ordered, -> { order(:name) }
end
