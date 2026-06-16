class LocationUpdateConsumer < BaseConsumer
  LOCATION_HASH_TTL = 2.hours.to_i
  BUFFER_KEY_PREFIX = "location:buffer"
  LOCATION_KEY_PREFIX = "driver:location"

  def consume
    messages.each do |message|
      payload = message.payload
      process_location(payload)
    rescue StandardError => e
      Rails.logger.error("[LocationUpdateConsumer] Error processing message: #{e.message} | payload: #{payload}")
    end
  end

  private

  def process_location(payload)
    driver_id    = payload["driver_id"]
    lat          = payload["latitude"].to_f
    lng          = payload["longitude"].to_f
    bearing      = payload["bearing"]&.to_f
    speed_kmh    = payload["speed_kmh"]&.to_f
    accuracy     = payload["accuracy_meters"]&.to_i
    vehicle_type = payload["vehicle_type"]
    captured_at  = Time.at(payload["captured_at"].to_i)

    # 1. MySQL upsert — one row per driver
    DriverLocation.upsert_for_driver(
      delivery_partner_id: driver_id,
      latitude:            lat,
      longitude:           lng,
      bearing:             bearing,
      speed_kmh:           speed_kmh,
      accuracy_meters:     accuracy,
      captured_at:         captured_at
    )

    # 2. Redis updates
    REDIS_POOL.with do |redis|
      redis.multi do |tx|
        # GEO index — keeps proximity search current
        tx.geoadd(DriverAvailabilityService::GEO_KEY, lng, lat, driver_id.to_s)

        # Full location hash — fast read for assignment engine (Phase 5)
        tx.hset(
          "#{LOCATION_KEY_PREFIX}:#{driver_id}",
          "latitude",    lat,
          "longitude",   lng,
          "bearing",     bearing.to_s,
          "speed_kmh",   speed_kmh.to_s,
          "accuracy",    accuracy.to_s,
          "captured_at", captured_at.to_i.to_s
        )
        tx.expire("#{LOCATION_KEY_PREFIX}:#{driver_id}", LOCATION_HASH_TTL)

        # HSET driver:location:<id> — full location details as a Redis hash. Phase 5 
        # reads this for speed/bearing without hitting MySQL. TTL 2 hours — if driver goes 
        # offline, stale location auto-expires

        # Location buffer — batch history writes (Phase 4)
        tx.rpush(
          "#{BUFFER_KEY_PREFIX}:#{driver_id}",
          { lat: lat, lng: lng, bearing: bearing, speed_kmh: speed_kmh,
            accuracy: accuracy, ts: captured_at.to_i }.to_json
        )

        # RPUSH location:buffer:<id> — appends this ping to a Redis list. Phase 4
        # will read this buffer and batch-write to a location_histories MySQL table every N 
        # seconds instead of one write per ping
      end
    end

    # 3. ActionCable broadcast — customer sees driver moving on map
    broadcast_to_customer(driver_id, lat, lng, bearing, speed_kmh)

    # 4. GPS fraud detection
    GpsFraudDetectorService.new(
      driver_id:    driver_id,
      speed_kmh:    speed_kmh,
      vehicle_type: vehicle_type
    ).call

    Rails.logger.debug("[LocationUpdateConsumer] driver=#{driver_id} lat=#{lat} lng=#{lng} speed=#{speed_kmh}")
  end

  def broadcast_to_customer(driver_id, lat, lng, bearing, speed_kmh)
    active_order = Order.where(
      delivery_partner_id: driver_id,
      status:              %w[driver_assigned picked_up out_for_delivery]
    ).select(:id).first

    return unless active_order

    ActionCable.server.broadcast(
      "tracking:order_#{active_order.id}",
      {
        driver_id:  driver_id,
        latitude:   lat,
        longitude:  lng,
        bearing:    bearing,
        speed_kmh:  speed_kmh,
        updated_at: Time.current.to_i
      }
    )
  end
end
