Resque.redis    = Redis.new(url: ENV.fetch("REDIS_URL") { "redis://127.0.0.1:6379/0" })
Resque.logger   = Rails.logger
Resque.schedule = YAML.load_file(Rails.root.join("config/resque_schedule.yml"))
