class LocationUpdateConsumer < BaseConsumer
  def consume
    messages.each do |message|
      logger.debug("[LocationUpdateConsumer] Received: #{message.payload}")
    end
  end
end
