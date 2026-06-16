class LocationHistory < ApplicationRecord
  belongs_to :delivery_partner

  validates :latitude, :longitude, :captured_at, presence: true
end

# This table stores the full movement history of every driver — every GPS ping ever 
# received, permanently.
