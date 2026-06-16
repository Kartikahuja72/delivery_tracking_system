class GpsFraudDetectorService
  MAX_SPEEDS = {
    "bike"     => 120,
    "scooter"  => 100,
    "bicycle"  => 40,
    "car"      => 180
  }.freeze

  DEFAULT_MAX_SPEED = 150

  def initialize(driver_id:, speed_kmh:, vehicle_type:)
    @driver_id    = driver_id
    @speed_kmh    = speed_kmh.to_f
    @vehicle_type = vehicle_type.to_s
  end

  def call
    return unless @speed_kmh > 0

    max_speed = MAX_SPEEDS.fetch(@vehicle_type, DEFAULT_MAX_SPEED)
    return unless @speed_kmh > max_speed

    Rails.logger.warn("[GpsFraudDetectorService] Driver #{@driver_id} speed #{@speed_kmh} km/h exceeds max #{max_speed} for #{@vehicle_type}")

    KafkaProducerService.publish(
      topic:   :fraud_events,
      key:     @driver_id.to_s,
      payload: {
        driver_id:   @driver_id,
        signal_type: "impossible_speed",
        severity:    @speed_kmh > max_speed * 2 ? "high" : "medium",
        signals:     { speed_kmh: @speed_kmh, max_allowed: max_speed, vehicle_type: @vehicle_type },
        detected_at: Time.current.to_i
      }
    )
  end
end
