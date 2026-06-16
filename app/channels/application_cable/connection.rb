module ApplicationCable
  class Connection < ActionCable::Connection::Base

    # ActionCable uses WebSockets — there's no HTTP request per message, so 
    # authenticate_user! before_action doesn't run. Need a separate auth mechanism

    identified_by :current_user

    # identified_by — ActionCable's way of tagging a connection. Sets current_user 
    # on the connection object. All channels inherit this.

    def connect
      self.current_user = find_verified_user
    end

    private

    def find_verified_user
      token   = request.params[:token] || request.headers["Authorization"]&.split(" ")&.last
      payload = JwtService.decode(token)

      unless payload[:type] == "access"
        reject_unauthorized_connection
      end

      if JwtService.blacklisted?(payload[:jti])
        reject_unauthorized_connection
      end

      user = User.find_by(id: payload[:user_id])
      user || reject_unauthorized_connection
    rescue StandardError
      reject_unauthorized_connection
    end
  end
end

# Token comes from WebSocket URL: ws://localhost:3000/cable?token=<access_token>.
# Also accepts Authorization header for flexibility.
