namespace :phase4 do
  desc "Verify Phase 4 — Redis GEO index state and flush location history to MySQL"
  task verify: :environment do
    puts "\n==============================="
    puts "  Phase 4 — Verification"
    puts "===============================\n\n"

    # ── Redis GEO index ───────────────────────────────────────────────────────
    geo_count = REDIS_POOL.with { |r| r.zcard(DriverAvailabilityService::GEO_KEY) }
    online    = REDIS_POOL.with { |r| r.smembers(DriverAvailabilityService::ONLINE_SET) }
    available = REDIS_POOL.with { |r| r.smembers(DriverAvailabilityService::AVAILABLE_SET) }

    puts "── Redis State ─────────────────────────────────────────────────"
    puts "  drivers:geo members    : #{geo_count}"
    puts "  online_drivers         : #{online.join(", ").presence || "(empty)"}"
    puts "  available_drivers      : #{available.join(", ").presence || "(empty)"}"
    puts ""

    # ── Location buffers ──────────────────────────────────────────────────────
    puts "── Location Buffers (location:buffer:<id>) ─────────────────────"
    if online.empty?
      puts "  No online drivers — run simulate_driver.rb first"
    else
      online.each do |driver_id|
        count = REDIS_POOL.with { |r| r.llen("location:buffer:#{driver_id}") }
        puts "  driver #{driver_id} : #{count} pings buffered"
      end
    end
    puts ""

    # ── Flush location history ────────────────────────────────────────────────
    puts "── Flushing location:buffer → location_histories ───────────────"
    before = LocationHistory.count
    FlushLocationHistoryJob.perform
    after  = LocationHistory.count

    puts "  Before flush : #{before} rows"
    puts "  After flush  : #{after} rows"
    puts "  Written      : #{after - before} new pings"
    puts ""

    # ── MySQL location_histories ──────────────────────────────────────────────
    puts "── location_histories table ────────────────────────────────────"
    puts "  Total rows   : #{LocationHistory.count}"
    DeliveryPartner.where(id: online).each do |dp|
      count = LocationHistory.where(delivery_partner_id: dp.id).count
      latest = LocationHistory.where(delivery_partner_id: dp.id).order(captured_at: :desc).first
      puts "  Driver #{dp.id} (#{dp.first_name}) : #{count} rows, latest: #{latest&.captured_at}"
    end
    puts ""

    # ── NearbyDriversService sanity call ─────────────────────────────────────
    puts "── NearbyDriversService.search (lat=12.9716, lng=77.5946, r=6km) "
    drivers = NearbyDriversService.search(latitude: 12.9716, longitude: 77.5946, radius_km: 6)
    if drivers.empty?
      puts "  No drivers found — are drivers online and available?"
    else
      drivers.each do |d|
        puts "  driver_id=#{d[:driver_id]}  name=#{d[:name]}  dist=#{d[:distance_km]}km  speed=#{d[:speed_kmh]}km/h"
      end
    end
    puts ""
    puts "===============================\n\n"
  end
end
