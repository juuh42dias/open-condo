require_relative "boot"

require "rails/all"

# Require the gems listed in Gemfile, including any gems
# you've limited to :test, :development, or :production.
Bundler.require(*Rails.groups)

module OpenCondo
  class Application < Rails::Application
    # Initialize configuration defaults for Rails 8.1.
    config.load_defaults 8.1

    # Autoload lib/ (excluding non-Ruby asset/task directories).
    config.autoload_lib(ignore: %w[assets tasks])

    # Supported locales: English (US) default, Brazilian Portuguese and Spanish.
    # Built-in Rails translations (dates, validations, pluralization) fall back to :en.
    config.i18n.available_locales = [:"en-US", :"pt-BR", :es]
    config.i18n.default_locale = :"en-US"
    config.i18n.fallbacks = [:en]

    # Configuration for the application, engines, and railties goes here.
    #
    # These settings can be overridden in specific environments using the files
    # in config/environments, which are processed later.
    #
    # config.time_zone = "Central Time (US & Canada)"
    # config.eager_load_paths << Rails.root.join("extras")
  end
end
