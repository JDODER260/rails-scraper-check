# frozen_string_literal: true

module ScraperCheck
  module OnRails
    class Railtie < ::Rails::Railtie
      config.scraper_check = ActiveSupport::OrderedOptions.new

      # After everybody else, so that Devise's comes before it.
      initializer "scraper_check.middleware", after: :load_config_initializers do |app|
        app.middleware.use Middleware
        app.middleware.insert_before 0, PolicyMiddleware
      end

      rake_tasks { load File.expand_path("tasks.rake", __dir__) }
      generators { require_relative "../../generators/scraper_check/install_generator" }
    end
  end
end
