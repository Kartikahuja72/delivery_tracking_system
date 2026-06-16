#!/usr/bin/env ruby
# Usage: ruby scripts/test_phase4.rb <admin_or_merchant_token> [latitude] [longitude]
#
# Tests Phase 4 — calls GET /drivers/nearby and prints the result.
# Run AFTER simulate_driver.rb so drivers are in the GEO index.

require "net/http"
require "json"
require "uri"

TOKEN    = ARGV[0] || abort("Usage: ruby scripts/test_phase4.rb <admin_token> [lat] [lng]")
LAT      = ARGV[1] || "12.9716"
LNG      = ARGV[2] || "77.5946"
BASE_URL = ENV.fetch("BASE_URL", "http://localhost:3000")

def get(path, token)
  uri  = URI("#{BASE_URL}#{path}")
  http = Net::HTTP.new(uri.host, uri.port)
  req  = Net::HTTP::Get.new(uri)
  req["Authorization"] = "Bearer #{token}"
  req["Content-Type"]  = "application/json"
  http.request(req)
rescue => e
  abort("Request failed: #{e.message}")
end

def print_divider; puts "=" * 60; end

print_divider
puts "  Phase 4 — Nearby Drivers Test"
print_divider
puts "  Search center : lat=#{LAT}, lng=#{LNG}"
puts "  Token         : #{TOKEN[0..30]}..."
puts ""

# ── Test 1: Default radius (5km) ─────────────────────────────────────────────
puts "[ TEST 1 ]  GET /drivers/nearby  (default radius 5km)"
resp = get("/drivers/nearby?latitude=#{LAT}&longitude=#{LNG}", TOKEN)
puts "  Status : #{resp.code}"
body = JSON.parse(resp.body) rescue {}
if resp.code.to_i == 200
  puts "  Count  : #{body["count"]} driver(s) found within #{body["radius_km"]}km"
  body["drivers"]&.each do |d|
    puts "  ──────────────────────────────────────"
    puts "  driver_id    : #{d["driver_id"]}"
    puts "  name         : #{d["name"]}"
    puts "  vehicle      : #{d["vehicle_type"]}"
    puts "  distance     : #{d["distance_km"]} km"
    puts "  lat/lng      : #{d["latitude"]}, #{d["longitude"]}"
    puts "  speed        : #{d["speed_kmh"]} km/h"
    puts "  bearing      : #{d["bearing"]}°"
    puts "  last_updated : #{d["last_updated_at"] ? Time.at(d["last_updated_at"]) : "N/A"}"
  end
  puts "  ──────────────────────────────────────" if body["drivers"]&.any?
else
  puts "  Error : #{body}"
end

puts ""

# ── Test 2: Small radius (1km) ───────────────────────────────────────────────
puts "[ TEST 2 ]  GET /drivers/nearby  (tight radius 1km)"
resp2 = get("/drivers/nearby?latitude=#{LAT}&longitude=#{LNG}&radius_km=1", TOKEN)
body2 = JSON.parse(resp2.body) rescue {}
puts "  Status : #{resp2.code}  →  #{body2["count"]} driver(s) within 1km"

puts ""

# ── Test 3: Large radius (20km) ──────────────────────────────────────────────
puts "[ TEST 3 ]  GET /drivers/nearby  (wide radius 20km)"
resp3 = get("/drivers/nearby?latitude=#{LAT}&longitude=#{LNG}&radius_km=20", TOKEN)
body3 = JSON.parse(resp3.body) rescue {}
puts "  Status : #{resp3.code}  →  #{body3["count"]} driver(s) within 20km"

puts ""

# ── Test 4: Invalid coordinates ──────────────────────────────────────────────
puts "[ TEST 4 ]  GET /drivers/nearby  (invalid coords — London)"
resp4 = get("/drivers/nearby?latitude=51.5074&longitude=-0.1278", TOKEN)
puts "  Status : #{resp4.code}  (expected 422)"
puts "  Body   : #{resp4.body}"

puts ""

# ── Test 5: Missing coordinates ──────────────────────────────────────────────
puts "[ TEST 5 ]  GET /drivers/nearby  (missing lat/lng — should return 0 or 422)"
resp5 = get("/drivers/nearby", TOKEN)
puts "  Status : #{resp5.code}"
puts "  Body   : #{resp5.body}"

puts ""
print_divider
puts "  Done. To verify location history flush:"
puts "  bundle exec rails phase4:verify"
print_divider
puts ""
