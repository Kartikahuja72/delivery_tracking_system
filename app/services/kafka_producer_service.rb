module KafkaProducerService
  TOPICS = {
    order_events:        "order.events",
    location_updates:    "location.updates",
    notification_events: "notification.events",
    fraud_events:        "fraud.events"
  }.freeze

  def self.publish(topic:, key:, payload:)
    topic_name = TOPICS.fetch(topic.to_sym) { raise ArgumentError, "Unknown Kafka topic: #{topic}" }

    KAFKA_PRODUCER.produce_async(
      topic:         topic_name,
      payload:       payload.to_json,
      partition_key: key.to_s
    )
  rescue ArgumentError
    raise
  rescue WaterDrop::Errors::ProduceError, Rdkafka::RdkafkaError => e
    Rails.logger.error("[KafkaProducerService] Failed to publish to #{topic}: #{e.message}")
  rescue StandardError => e
    Rails.logger.error("[KafkaProducerService] Failed to publish to #{topic}: #{e.message}")
  end

  def self.publish_sync(topic:, key:, payload:)
    topic_name = TOPICS.fetch(topic.to_sym) { raise ArgumentError, "Unknown Kafka topic: #{topic}" }

    KAFKA_PRODUCER.produce_sync(
      topic:         topic_name,
      payload:       payload.to_json,
      partition_key: key.to_s
    )
  rescue ArgumentError
    raise
  rescue WaterDrop::Errors::ProduceError, Rdkafka::RdkafkaError => e
    Rails.logger.error("[KafkaProducerService] Sync publish failed for #{topic}: #{e.message}")
  rescue StandardError => e
    Rails.logger.error("[KafkaProducerService] Sync publish failed for #{topic}: #{e.message}")
  end
end
