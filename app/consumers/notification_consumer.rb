class NotificationConsumer < BaseConsumer
  def consume
    messages.each do |message|
      logger.debug("[NotificationConsumer] Received: #{message.payload}")
    end
  end
end
