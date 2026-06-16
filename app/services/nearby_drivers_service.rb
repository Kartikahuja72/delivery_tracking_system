class NearbyDriversService
  DEFAULT_RADIUS_KM = 5 # if no radius given, search 5km around the point. Reasonable for city delivery.
  DEFAULT_LIMIT     = 10
  MAX_RADIUS_KM     = 50 # a caller can't pass radius_km: 5000 and get every driver in India. Capped at 50km. Same for MAX_LIMIT = 50 — prevents someone fetching 10,000 results.
  MAX_LIMIT         = 50

  def self.search(latitude:, longitude:, radius_km: DEFAULT_RADIUS_KM, limit: DEFAULT_LIMIT)
    radius_km = [radius_km.to_f, MAX_RADIUS_KM].min # Always within safe bounds regardless of what the controller passes.
    limit     = [limit.to_i,     MAX_LIMIT].min

    # GEOSEARCH returns drivers sorted by distance ascending, with distance + coords
    geo_results = REDIS_POOL.with do |redis|
      redis.call(
        "GEOSEARCH",
        DriverAvailabilityService::GEO_KEY, # The GEO sorted set — populated by GEOADD
        "FROMLONLAT", longitude.to_f, latitude.to_f, # Search from a coordinate, not from an existing member
        "BYRADIUS", radius_km, "km", # Circular search area, in kilometers
        "ASC", "COUNT", limit, # Return closest drivers first Return at most N results
        "WITHCOORD", "WITHDIST" 
      )
    end
    # Include each driver's stored coordinates in the response
    # Include the actual distance from search center to each driver

    # [
    #   ["2",  "0.87", ["77.5962", "12.9718"]],   # id, distance, [lng, lat]
    #   ["5",  "2.14", ["77.6120", "12.9740"]],
    #   ["11", "4.53", ["77.6350", "12.9760"]]
    # ]

    # Why O(N + log M) not O(M)?
    # Redis GEO is a sorted set where the score is the geohash of the coordinate. GEOSEARCH
    # doesn't scan every member — it uses the sorted set's skip list to jump to the geohash 
    # range that covers your radius, then scans only those. N = drivers in result, M = total drivers in index

    return [] if geo_results.empty?

    driver_ids = geo_results.map { |r| r[0] }

    # Batch SISMEMBER via pipeline — one Redis round-trip
    available_flags = REDIS_POOL.with do |redis|
      redis.pipelined { |pipe| driver_ids.each { |id| pipe.sismember(DriverAvailabilityService::AVAILABLE_SET, id) } }
    end
    available_ids = driver_ids.each_with_index.filter_map { |id, i| id if available_flags[i] }

    # What is pipelining?
    # Without pipeline, for 3 drivers you'd do:


    # Client → SISMEMBER available_drivers "2" → Redis → Client   (1 round-trip)
    # Client → SISMEMBER available_drivers "5" → Redis → Client   (1 round-trip)
    # Client → SISMEMBER available_drivers "11" → Redis → Client  (1 round-trip)

    # 3 network round-trips, each ~0.2ms = 0.6ms minimum.
    # With pipeline:

    # Client → SISMEMBER "2" + SISMEMBER "5" + SISMEMBER "11" → Redis → Client  (1 round-trip)
    # All 3 commands sent in one TCP packet. One round-trip regardless of N. At 20 drivers that's 20× faster.


    return [] if available_ids.empty?

    # Build geo lookup map: driver_id → { distance_km, latitude, longitude }
    geo_map = geo_results.each_with_object({}) do |(id, dist, coord), h|
      h[id] = { distance_km: dist.to_f.round(2), longitude: coord[0].to_f, latitude: coord[1].to_f }
    end

    # {
    #   "2"  => { distance_km: 0.87, longitude: 77.5962, latitude: 12.9718 },
    #   "11" => { distance_km: 4.53, longitude: 77.6350, latitude: 12.9760 }
    # }


    # Batch read live location hashes — one pipeline round-trip
    location_hashes = REDIS_POOL.with do |redis|
      redis.pipelined { |pipe| available_ids.each { |id| pipe.hgetall("driver:location:#{id}") } }
    end

    # Only fetches for available drivers — not all geo results. No point reading
    # location data for a driver who's busy.
    # HGETALL driver:location:2 returns the hash

    location_map = available_ids.zip(location_hashes).to_h

    # ["2", "11"].zip([{...hash_for_2...}, {...hash_for_11...}])
    # # => [["2", {...}], ["11", {...}]]
    # .to_h
    # # => { "2" => {...}, "11" => {...} }

    # Turns two parallel arrays into a hash for O(1) lookup.


    # Single MySQL query for all available driver profiles
    partners = DeliveryPartner.where(id: available_ids).index_by { |p| p.id.to_s }

    # { "2" => #<DeliveryPartner id=2 ...>, "11" => #<DeliveryPartner id=11 ...> }


    available_ids.filter_map do |id|
      partner = partners[id]
      next unless partner

      geo = geo_map[id]
      loc = location_map[id] || {}

      {
        driver_id:       partner.id,
        name:            partner.full_name,
        vehicle_type:    partner.vehicle_type,
        vehicle_number:  partner.vehicle_number,
        distance_km:     geo[:distance_km],
        latitude:        geo[:latitude],
        longitude:       geo[:longitude],
        bearing:         loc["bearing"]&.to_f,
        speed_kmh:       loc["speed_kmh"]&.to_f,
        accuracy_meters: loc["accuracy"]&.to_i,
        last_updated_at: loc["captured_at"]&.to_i
      }
    end
  end
end
