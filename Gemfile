source "https://rubygems.org"

gem "rails", "~> 8.0.5"
gem "mysql2", "~> 0.5"
gem "puma", ">= 5.0"
gem "tzinfo-data", platforms: %i[ windows jruby ]
gem "bootsnap", require: false

# Auth
gem "jwt"
gem "bcrypt", "~> 3.1.7"

# State machine
gem "aasm"

# Redis
gem "redis", "~> 5.0"
gem "connection_pool" # Redis with pooling

# Background jobs
gem "resque"
gem "resque-scheduler"
gem "resque-retry"

# Kafka
gem "karafka"

# API
gem "rack-cors"
gem "rack-attack"
gem "active_model_serializers"

# Phone validation
gem "phonelib"

gem 'kaminari', '~> 1.2', '>= 1.2.1' 

group :development, :test do
  gem "debug", platforms: %i[ mri windows ], require: "debug/prelude"
  gem "brakeman", require: false
  gem "rubocop-rails-omakase", require: false
end
