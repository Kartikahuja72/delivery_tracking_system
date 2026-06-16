#!/usr/bin/env ruby
# Usage: ruby scripts/simulate_driver.rb <driver_token> <order_id>
#
# Simulates a bike driver moving from MG Road → Indiranagar, Bangalore
# over 30 seconds — one GPS ping per second.
# Ping #20 sends an impossible speed (350 km/h) to trigger fraud detection.
# Watch the WebSocket terminal to see broadcasts arrive in real-time.

require "net/http"
require "json"
require "uri"

DRIVER_TOKEN = ARGV[0] || abort("Missing driver_token.\nUsage: ruby scripts/simulate_driver.rb <driver_token> [order_id]")
ORDER_ID     = ARGV[1]
BASE_URL     = ENV.fetch("BASE_URL", "http://localhost:3000")

TOTAL_PINGS  = 30
FRAUD_AT     = 20   # ping index (1-based) that sends impossible speed

# Route: MG Road (12.9716, 77.5946) → Indiranagar (12.9784, 77.6408)
START_LAT = 12.9716
START_LNG = 77.5946
END_LAT   = 12.9784
END_LNG   = 77.6408

def interpolate(from, to, step, total)
  from + (to - from) * (step.to_f / (total - 1))
end

def send_ping(lat, lng, speed, bearing, token)
  uri  = URI("#{BASE_URL}/locations")
  http = Net::HTTP.new(uri.host, uri.port)
  req  = Net::HTTP::Post.new(uri.path)
  req["Content-Type"]  = "application/json"
  req["Authorization"] = "Bearer #{token}"
  req.body = {
    latitude:        lat.round(6),
    longitude:       lng.round(6),
    accuracy_meters: 8,
    speed_kmh:       speed,
    bearing:         bearing,
    captured_at:     Time.now.to_i
  }.to_json
  http.request(req)
rescue => e
  "error: #{e.message}"
end

puts ""
puts "================================================================"
puts "  Driver Simulation — MG Road → Indiranagar (30 seconds)"
puts "================================================================"
puts "  Driver token : #{DRIVER_TOKEN[0..30]}..."
puts "  Order ID     : #{ORDER_ID || "not set (no WebSocket broadcast)"}"
puts "  Fraud ping   : ##{FRAUD_AT} (speed = 350 km/h)"
puts "  Interval     : 1 ping / second"
puts "================================================================"
puts ""
puts "Make sure WebSocket is connected before continuing."
print "Starting in 3 seconds... "
3.downto(1) { |i| print "#{i} "; sleep 1 }
puts "\n\n"

TOTAL_PINGS.times do |i|
  step    = i
  lat     = interpolate(START_LAT, END_LAT, step, TOTAL_PINGS)
  lng     = interpolate(START_LNG, END_LNG, step, TOTAL_PINGS)
  bearing = 65.0
  speed   = if (i + 1) == FRAUD_AT
              350.0
            else
              20 + (i % 5) * 3   # oscillates 20, 23, 26, 29, 32
            end

  label   = (i + 1) == FRAUD_AT ? " *** FRAUD PING ***" : ""
  t_start = Time.now

  response = send_ping(lat, lng, speed, bearing, DRIVER_TOKEN)
  elapsed  = ((Time.now - t_start) * 1000).round

  status = response.respond_to?(:code) ? response.code.to_i : 0
  status_label = case status
                 when 204 then "204 OK   "
                 when 429 then "429 THROTTLE"
                 when 401 then "401 UNAUTH  "
                 when 422 then "422 INVALID "
                 else          "#{status} ERROR   "
                 end

  puts "[#{(i + 1).to_s.rjust(2)}/#{TOTAL_PINGS}]  #{status_label}  " \
       "lat=#{lat.round(4)}  lng=#{lng.round(4)}  " \
       "speed=#{speed.to_s.rjust(5)} km/h  #{elapsed}ms#{label}"

  # Sleep remaining time to keep exactly 1s intervals
  sleep_time = 1.0 - (Time.now - t_start)
  sleep(sleep_time) if sleep_time > 0
end

puts ""
puts "================================================================"
puts "  Simulation complete."
puts ""
puts "  Check in WebSocket terminal — you should have received"
puts "  #{TOTAL_PINGS} broadcast messages with moving lat/lng."
puts ""
puts "  Verify in Rails console:"
puts "    REDIS_POOL.with { |r| r.hgetall('driver:location:*') }"
puts "    REDIS_POOL.with { |r| r.llen('location:buffer:*') }"
puts "================================================================"
puts ""
