class DeadLetterConsumer < BaseConsumer
  def consume
    messages.each do |message|
      Rails.logger.error(
        "[DeadLetterConsumer] topic=#{message.topic} partition=#{message.partition} " \
        "offset=#{message.offset} payload=#{message.raw_payload}"
      )
    end
  end
end
