class JwtService
  SECRET          = Rails.application.secret_key_base
  ACCESS_TTL      = 15 * 60          # 15 minutes
  REFRESH_TTL     = 7 * 24 * 60 * 60 # 7 days
  ALGORITHM       = "HS256"

  def self.encode_access(payload)
    payload = payload.merge(exp: Time.now.to_i + ACCESS_TTL, type: "access")
    JWT.encode(payload, SECRET, ALGORITHM)
  end

  def self.encode_refresh(payload)
    payload = payload.merge(exp: Time.now.to_i + REFRESH_TTL, type: "refresh")
    JWT.encode(payload, SECRET, ALGORITHM)
  end

  def self.decode(token)
    decoded = JWT.decode(token, SECRET, true, algorithm: ALGORITHM)
    HashWithIndifferentAccess.new(decoded.first)
  rescue JWT::ExpiredSignature
    raise AuthenticationError, "Token has expired"
  rescue JWT::DecodeError
    raise AuthenticationError, "Invalid token"
  end

  def self.blacklisted?(jti)
    REDIS_POOL.with { |r| r.exists?("jwt:blacklist:#{jti}") }
  end

  def self.blacklist!(jti, exp)
    ttl = exp - Time.now.to_i
    REDIS_POOL.with { |r| r.setex("jwt:blacklist:#{jti}", ttl, "1") } if ttl.positive?
  end
end
