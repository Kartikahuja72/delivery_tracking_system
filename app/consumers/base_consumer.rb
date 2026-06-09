class BaseConsumer < Karafka::BaseConsumer
  private

  def logger
    Karafka.logger
  end

  def handle_error(error, context: nil)
    logger.error("[#{self.class.name}] Error processing message: #{error.message}")
    logger.error("[#{self.class.name}] Context: #{context}") if context
    logger.error(error.backtrace.first(5).join("\n"))
  end
end
