module Authenticatable
  extend ActiveSupport::Concern

  included do
    before_action :authenticate_user!
  end

  private

  def authenticate_user!
    token = extract_token
    raise AuthenticationError, "Token missing" if token.blank?

    payload = JwtService.decode(token)
    raise AuthenticationError, "Invalid token type" if payload[:type] != "access"
    raise AuthenticationError, "Token revoked" if JwtService.blacklisted?(payload[:jti])

    @current_user = User.find(payload[:user_id])
  rescue ActiveRecord::RecordNotFound
    raise AuthenticationError, "User not found"
  end

  def current_user
    @current_user
  end

  def require_role!(*roles)
    raise AuthorizationError, "Access denied" unless roles.map(&:to_s).include?(current_user.role)
  end

  def extract_token
    header = request.headers["Authorization"]
    header&.split(" ")&.last
  end
end
