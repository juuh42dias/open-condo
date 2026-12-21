source "https://rubygems.org"
git_source(:github) { |repo| "https://github.com/#{repo}.git" }

ruby "4.0.10"

# Deploy with Kamal - containers for Rails [https://kamal-deploy.org]
gem "kamal", require: false

# Bundle edge Rails instead: gem "rails", github: "rails/rails", branch: "main"
gem "rails", "~> 8.1"

# Use postgresql as the database for Active Record
gem "pg", "~> 1.6.1"

# Use the Puma web server [https://github.com/puma/puma]
gem "puma", "~> 6.4"

# Use JavaScript with ESM import maps [https://github.com/rails/importmap-rails]
gem "importmap-rails", "~> 2.2"

# Hotwire for reactive, SPA-like interactions without a client framework
gem "turbo-rails", "~> 2.0"
gem "stimulus-rails", "~> 1.3"

# Build JSON APIs with ease [https://github.com/rails/jbuilder]
gem "jbuilder", "~> 2.15"

# Locale data (date/time formats, pluralization, validation messages) for pt-BR, es and more
gem "rails-i18n", "~> 8.1"

# Rails 8 database-backed adapters for cache, Active Job and Action Cable
gem "solid_cache", "~> 1.0"
gem "solid_queue", "~> 1.7"
gem "solid_cable", "~> 4.1"

# Redis adapter remains available for optional external Action Cable setups
gem "redis", "~> 5.0"

# Use Active Model has_secure_password [https://guides.rubyonrails.org/active_model_basics.html#securepassword]
gem "bcrypt", "~> 3.1"
gem "devise", "~> 5.0"

# Windows does not include zoneinfo files, so bundle the tzinfo-data gem
gem "tzinfo-data", platforms: %i[ mingw mswin x64_mingw jruby ]

# Reduces boot times through caching; required in config/boot.rb
gem "bootsnap", require: false

# Modern asset pipeline (Rails 8 default): serves versioned assets via digests
gem "propshaft", "~> 1.3"

# Use Active Storage variants [https://guides.rubyonrails.org/active_storage_overview.html#transforming-images]
gem "image_processing", "~> 1.14"

group :development, :test do
  # See https://guides.rubyonrails.org/debugging_rails_applications.html#debugging-with-the-debug-gem
  gem "debug", platforms: %i[ mri mingw x64_mingw jruby ]
  gem "dotenv-rails", "~> 3.2"
  gem "rubocop", "~> 1.80"
  gem "rubocop-rails", "~> 2.24"
  gem "rubocop-performance", "~> 1.21"
  gem "brakeman", "~> 6.1"
  gem "bundler-audit", "~> 0.9"
  gem "repl_type_completor"
end

group :development do
  # Use console on exceptions pages [https://github.com/rails/web-console]
  gem "web-console", "~> 4.2"

  # Add speed badges [https://github.com/MiniProfiler/rack-mini-profiler]
  gem "rack-mini-profiler", "~> 3.1"
end

group :test do
  # Use system testing [https://guides.rubyonrails.org/testing.html#system-testing]
  gem "capybara", "~> 3.40"
  gem "selenium-webdriver", "~> 4.11"
  gem "rspec-rails", "~> 8.1"
end

gem "packwerk", "~> 3.2"

gem "packs", "~> 0.0.41"
gem "packs-rails", "~> 0.0.5"

gem "trace_location", "~> 1.2"
