class Rack::Attack
  # Throttle GPS pings to 1 per second per driver.
  # Key is driver_id extracted from JWT so even if IP changes the limit holds.
  throttle("locations/driver", limit: 1, period: 1) do |req|
    if req.path == "/locations" && req.post?
      begin
        token   = req.get_header("HTTP_AUTHORIZATION")&.split(" ")&.last
        payload = JwtService.decode(token) if token
        payload&.dig("user_id")&.to_s
      rescue StandardError
        nil
      end
    end
  end

  # Only applies to POST /locations — other endpoints unaffected
  # Throttle key is the user_id from JWT — not IP. A driver on mobile changes IP 
  # constantly (4G → WiFi). IP-based throttling would be useless. JWT-based means 
  # the limit follows the driver regardless of network
  # limit: 1, period: 1 = max 1 request per second per driver
  # Returns the user_id string as the key — Rack::Attack counts by this key
  # rescue StandardError → nil — if token is invalid/missing, returns nil → no 
  # throttle applied (controller will reject it with 401 anyway)


  # Throttle login attempts to 10 per minute per IP — brute force protection
  # Brute force protection on login — max 10 attempts per minute per IP. Added here since 
  # we're setting up Rack::Attack anyway.

  throttle("auth/login", limit: 10, period: 60) do |req|
    req.ip if req.path == "/auth/login" && req.post?
  end

  # Return 429 JSON instead of default plain text
  # Default Rack::Attack response is plain text. This overrides it to return proper JSON so 
  # the mobile app can parse it.

  self.throttled_responder = lambda do |req|
    body = { error: "Too many requests. Slow down." }.to_json
    [429, { "Content-Type" => "application/json" }, [body]]
  end
end

Rails.application.config.middleware.use Rack::Attack


# Why rack-attack: Rack middleware — runs before Rails even sees the request. If a 
# buggy driver app sends 100 GPS pings per second, this kills it at the door before it 
# touches your controllers, Kafka, or Redis.