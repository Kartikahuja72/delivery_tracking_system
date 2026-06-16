class FlushLocationHistoryJob
  @queue = :location_history

  BUFFER_KEY_PREFIX = LocationUpdateConsumer::BUFFER_KEY_PREFIX

  def self.perform
    online_ids = REDIS_POOL.with { |r| r.smembers(DriverAvailabilityService::ONLINE_SET) }
    return if online_ids.empty?

    records = []
    now     = Time.current

    online_ids.each do |driver_id|
      # Atomically drain the buffer list for this driver
      pings = REDIS_POOL.with do |redis|
        redis.multi do |tx|
          tx.lrange("#{BUFFER_KEY_PREFIX}:#{driver_id}", 0, -1)
          tx.del("#{BUFFER_KEY_PREFIX}:#{driver_id}")
        end
      end.first
      # LRANGE key 0 -1 — reads the entire list. 0 = first element, -1 = last element. So 0 -1 means all elements
      # LRANGE key 0 -1 — reads the entire list. 0 = first element, -1 = last element. So 0 -1 means all elements.
      # DEL key — deletes the list entirely.
      # redis.multi — wraps both commands in a Redis transaction. Redis executes them atomically
      # — no other command can run between LRANGE and DEL. This matters because the Kafka consumer
      # is constantly doing RPUSH to this list while the job is running. Without MULTI:

      # Job:      LRANGE → reads 30 pings
      # Consumer: RPUSH  → adds ping #31          ← arrives between LRANGE and DEL
      # Job:      DEL    → deletes list including ping #31

      # Ping #31 is read by LRANGE but never written to MySQL — silently lost. With MULTI, the whole block is atomic
      # — #31 either arrives before the block (included in LRANGE) or after (goes into a new list that the next job run will drain).

      # .first — redis.multi returns an array of results: [lrange_result, del_result]. 
      # We only care about the LRANGE result (the pings array). .first gets it.




      next if pings.nil? || pings.empty?

      pings.each do |ping_json|
        ping = JSON.parse(ping_json)
        records << {
          delivery_partner_id: driver_id.to_i,
          latitude:            ping["lat"].to_f,
          longitude:           ping["lng"].to_f,
          bearing:             ping["bearing"]&.to_f,
          speed_kmh:           ping["speed_kmh"]&.to_f,
          accuracy_meters:     ping["accuracy"]&.to_i,
          captured_at:         Time.at(ping["ts"].to_i),
          created_at:          now,
          updated_at:          now
        }
      end
    end

    return if records.empty?

    LocationHistory.insert_all(records)
    Rails.logger.info("[FlushLocationHistoryJob] Flushed #{records.size} pings for #{online_ids.size} online drivers")
  rescue StandardError => e
    Rails.logger.error("[FlushLocationHistoryJob] Error: #{e.message}\n#{e.backtrace.first(3).join("\n")}")
  end
end
