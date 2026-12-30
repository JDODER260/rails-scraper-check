# frozen_string_literal: true

namespace :scraper_check do
  task checker: :environment do
    @scraper_check = ScraperCheck::OnRails.checker
  end

  desc "Download the newest address lists. Once a week is right"
  task update_lists: :checker do
    exit ScraperCheck::Cli.update_lists(@scraper_check)
  end

  desc "Would this address be asked, and why? scraper_check:explain[203.0.113.9]"
  task :explain, %i[address name] => :checker do |_, given|
    exit ScraperCheck::Cli.explain(@scraper_check, given[:address].to_s, given[:name].to_s)
  end

  desc "Who was asked, day by day. scraper_check:report[30] for more days"
  task :report, [:days] => :checker do |_, given|
    exit ScraperCheck::Cli.report(@scraper_check, given.fetch(:days, 7).to_i)
  end

  desc "What is kept about an address: scraper_check:kept_about[203.0.113.9]"
  task :kept_about, [:address] => :checker do |_, given|
    exit ScraperCheck::Cli.kept_about(@scraper_check, given[:address].to_s)
  end

  desc "Delete what is kept about an address: scraper_check:forget[203.0.113.9]"
  task :forget, [:address] => :checker do |_, given|
    exit ScraperCheck::Cli.kept_about(@scraper_check, given[:address].to_s, delete: true)
  end
end
