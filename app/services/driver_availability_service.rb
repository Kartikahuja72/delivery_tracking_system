class DriverAvailabilityService
  GEO_KEY        = "drivers:geo"
  ONLINE_SET     = "online_drivers"
  AVAILABLE_SET  = "available_drivers"
  LAST_SEEN_TTL  = 10.minutes.to_i  # seconds — job checks against this
  DB_SYNC_TTL    = 30               # seconds — throttle MySQL writes on heartbeat
  
  # LAST_SEEN_TTL = 600 — the heartbeat key lives 600 seconds. If no heartbeat comes in for 10 minutes, Redis auto-deletes the key. That's what the auto-offline job checks.
  # DB_SYNC_TTL = 30 — throttle window. Only one MySQL write allowed per driver per 30 seconds.

  # drivers:geo              → GEO sorted set  — GEOADD/ZREM/GEOSEARCH
  # online_drivers           → SET             — SADD/SREM/SMEMBERS
  # available_drivers        → SET             — SADD/SREM
  # driver:last_seen:<id>    → STRING          — SETEX with 600s TTL
  # driver:db_sync:<id>      → STRING          — SETEX with 30s TTL (throttle flag)


  def self.go_online(delivery_partner, latitude:, longitude:)
    ActiveRecord::Base.transaction do
      delivery_partner.update!(
        is_online:    true,
        is_available: true,
        last_seen_at: Time.current
      )

      DriverLocation.upsert_for_driver(
        delivery_partner_id: delivery_partner.id,
        latitude:            latitude,
        longitude:           longitude,
        captured_at:         Time.current
      )
    end

    REDIS_POOL.with do |redis|
      redis.multi do |tx| # Redis MULTI block = all 4 commands execute atomically. Either all succeed or none are applied
        tx.geoadd(GEO_KEY, longitude.to_f, latitude.to_f, delivery_partner.id.to_s)
        tx.sadd(ONLINE_SET, delivery_partner.id.to_s)
        tx.sadd(AVAILABLE_SET, delivery_partner.id.to_s)
        tx.setex(last_seen_key(delivery_partner.id), LAST_SEEN_TTL, Time.current.to_i.to_s)
      end
    end
  end

  # GEOADD stores the driver in Redis's built-in geospatial index — later used with 
  # GEOSEARCH to find nearby drivers by radius

  #  stores driver 3 at those coordinates in a geospatial index. Redis encodes this as a 52-bit integer (geohash internally) in a sorted set


  def self.go_offline(delivery_partner)
    delivery_partner.update!(is_online: false, is_available: false)

    REDIS_POOL.with do |redis|
      redis.multi do |tx|
        tx.zrem(GEO_KEY, delivery_partner.id.to_s) # ZREM drivers:geo "3" — removes driver 3 from the geospatial index.
        tx.srem(ONLINE_SET, delivery_partner.id.to_s) # removes from the online set.
        tx.srem(AVAILABLE_SET, delivery_partner.id.to_s) # moves from the available set.
        tx.del(last_seen_key(delivery_partner.id))
        tx.del(db_sync_key(delivery_partner.id))
      end
    end
  end

  # DEL driver:last_seen:3 — deletes the heartbeat timer key immediately. Without this, the key would sit in Redis for up to 10 minutes with a live TTL. AutoOfflineDriversJob would see the key, think the driver is alive, and do nothing 
  # DEL driver:db_sync:3 — deletes the MySQL throttle flag. This key has a 30-second TTL. If not deleted and the driver comes back online within 30 seconds, their first heartbeat won't write to MySQL because the flag still exists from the previous session. Clean reset so the next go_online starts fresh.

  def self.heartbeat(delivery_partner, latitude: nil, longitude: nil)
    now = Time.current.to_i

    REDIS_POOL.with do |redis|
      redis.setex(last_seen_key(delivery_partner.id), LAST_SEEN_TTL, now.to_s)
      redis.geoadd(GEO_KEY, longitude.to_f, latitude.to_f, delivery_partner.id.to_s) if latitude && longitude
    end

    # Throttle DB write — only once every 30 seconds per driver
    wrote_db = REDIS_POOL.with do |redis|
      redis.set(db_sync_key(delivery_partner.id), "1", nx: true, ex: DB_SYNC_TTL)
    end

    if wrote_db
      delivery_partner.update_columns(last_seen_at: Time.current)

      if latitude && longitude
        DriverLocation.upsert_for_driver(
          delivery_partner_id: delivery_partner.id,
          latitude:            latitude,
          longitude:           longitude,
          captured_at:         Time.current
        )
      end
    end
  end

  def self.last_seen_key(driver_id)
    "driver:last_seen:#{driver_id}"
  end

  def self.db_sync_key(driver_id)
    "driver:db_sync:#{driver_id}"
  end
end
