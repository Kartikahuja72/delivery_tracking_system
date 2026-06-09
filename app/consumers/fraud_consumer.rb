class FraudConsumer < BaseConsumer
  SEVERITY_ACTIONS = {
    "low"      => :log_signal,
    "medium"   => :alert_admin,
    "high"     => :suspend_driver,
    "critical" => :ban_driver
  }.freeze

  def consume
    messages.each do |message|
      payload  = message.payload
      severity = payload["severity"]
      logger.warn("[FraudConsumer] #{severity.upcase} signal for driver #{payload['driver_id']}: #{payload['signals']}")
    end
  end
end
