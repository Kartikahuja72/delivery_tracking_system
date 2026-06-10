class DriverLocation < ApplicationRecord
  belongs_to :delivery_partner

  validates :latitude,    presence: true,
                          numericality: { greater_than_or_equal_to: -90,  less_than_or_equal_to: 90 }
  validates :longitude,   presence: true,
                          numericality: { greater_than_or_equal_to: -180, less_than_or_equal_to: 180 }
  validates :captured_at, presence: true

  def self.upsert_for_driver(delivery_partner_id:, latitude:, longitude:, bearing: nil, speed_kmh: nil, accuracy_meters: nil, captured_at: Time.current)
    upsert(
      {
        delivery_partner_id: delivery_partner_id,
        latitude:            latitude,
        longitude:           longitude,
        bearing:             bearing,
        speed_kmh:           speed_kmh,
        accuracy_meters:     accuracy_meters,
        captured_at:         captured_at,
        created_at:          Time.current,
        updated_at:          Time.current
      },
      update_only: %i[latitude longitude bearing speed_kmh accuracy_meters captured_at updated_at]
    )
  end
end
