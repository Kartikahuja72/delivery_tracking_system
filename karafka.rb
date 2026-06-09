class KarafkaApp < Karafka::App
  setup do |config|
    config.kafka = {
      'bootstrap.servers': ENV.fetch("KAFKA_BROKERS") { "localhost:9092" }
    }
    config.client_id       = "delivery-app"
    config.concurrency     = 5
    config.max_wait_time   = 1_000   # ms
    config.shutdown_timeout = 60_000 # ms — must be > max_wait_time
  end

  TOPIC_CONFIG = { partitions: 3, replication_factor: 1 }.freeze

  routes.draw do
    topic "order.events" do
      consumer OrderEventConsumer
      dead_letter_queue(topic: "deadletter.delivery", max_retries: 5)
      config(**TOPIC_CONFIG)
    end

    topic "location.updates" do
      consumer LocationUpdateConsumer
      dead_letter_queue(topic: "deadletter.delivery", max_retries: 5)
      config(**TOPIC_CONFIG)
    end

    topic "notification.events" do
      consumer NotificationConsumer
      dead_letter_queue(topic: "deadletter.delivery", max_retries: 5)
      config(**TOPIC_CONFIG)
    end

    topic "fraud.events" do
      consumer FraudConsumer
      dead_letter_queue(topic: "deadletter.delivery", max_retries: 5)
      config(**TOPIC_CONFIG)
    end

    topic "deadletter.delivery" do
      consumer DeadLetterConsumer
      config(partitions: 1, replication_factor: 1)
    end
  end
end

Karafka.monitor.subscribe(Karafka::Instrumentation::LoggerListener.new)

# Standalone producer — works inside Rails (Puma, Resque) without `karafka server`.
# KarafkaApp routes + consumers are only used by `karafka server`.
KAFKA_PRODUCER = WaterDrop::Producer.new do |config|
  config.kafka = {
    'bootstrap.servers':     ENV.fetch("KAFKA_BROKERS") { "localhost:9092" },
    'request.required.acks': 'all',
    'message.timeout.ms':    30_000,
    'retries':               3
  }
  config.logger = Rails.logger
end
