class OrderEventConsumer < BaseConsumer
  def consume
    messages.each do |message|
      payload    = message.payload
      event_type = payload["event_type"]
      logger.info("[OrderEventConsumer] #{event_type} for order #{payload['order_id']}")
    end
  end
end
