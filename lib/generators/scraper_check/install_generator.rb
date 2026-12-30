# frozen_string_literal: true

require "rails/generators/base"

module ScraperCheck
  # bin/rails generate scraper_check:install
  class InstallGenerator < ::Rails::Generators::Base
    source_root File.expand_path("templates", __dir__)
    desc "Writes config/initializers/scraper_check.rb"

    def write = copy_file("scraper_check.rb", "config/initializers/scraper_check.rb")
  end
end
