# rails-scraper-check

An **"Are you human?" page for the visitors of your Rails site who look like scrapers and AI crawlers**, and only for them.

Most people never see it. A visitor who does ticks a box once and isn't asked again for 12 hours. **No address is ever blocked**:
everybody gets the check instead, so a real person behind a VPN can go on.

## Set it up

Rails 7.1 or newer, Ruby 3.2 or newer.

```
bundle add rails-scraper-check
bin/rails generate scraper_check:install
```

1. Make two free keys for your site at [Cloudflare Turnstile](https://www.cloudflare.com/products/turnstile/) (or hCaptcha, or reCAPTCHA v2).
   Your site doesn't have to be behind Cloudflare.
2. Put them in the environment, as `SCRAPER_CHECK_SITE_KEY` and `SCRAPER_CHECK_SECRET_KEY`, or in Rails' credentials:

```yaml
scraper_check:
  site_key: ...
  secret_key: ...
```

3. Look through `config/initializers/scraper_check.rb`, and deploy.

The live site downloads the address lists by itself, now and every week, into `storage/scraper_check/`. The first time takes a minute or two. Until there are
keys and lists, nobody is asked anything. To see who would be asked first, set `config.only_watch = true`.

**An API isn't a page.** Programs are supposed to use it, so it belongs in `exempt_paths`. `/api/` and `/webhooks/` are there already.

## Who is asked

Programs that say they are scrapers, addresses of known scrapers, rented servers, VPNs and Tor, browsers that don't send what a real one always
sends, whoever asks for hidden files like `/.env`, and anybody who opens more than 60 different pages in a minute.

**Never asked:** people who are signed in, whoever passed, the real crawlers of Google, Bing, Apple and DuckDuckGo,
uptime monitors, your own server, and anything but opening a page. When something breaks (the store, the lists, the provider), the visitor gets through.

## In Rails

* **Signed in:** whoever Devise knows is never asked. For the sign-in that comes with Rails 8, take the `#` off the last line of the initializer.
* **Behind a proxy** on the same server or in a private network (nginx, Kamal, Heroku), nothing is needed: `X-Forwarded-For` is read, but only from there, so
  nobody can make it up. A proxy with a public address goes in `config.action_dispatch.trusted_proxies` or `trusted_proxies`.
* **Several processes or servers:** counts are in `Rails.cache`, if they all share it (Redis, Memcached, Solid Cache). Otherwise each process counts for itself, and
  the page limits are that many times as high.
* **Never asked at:** `/up`, `/cable`, Active Storage's files and your assets.
* **Content-Security-Policy:** the check's box is let in on the check page, and only there, and gets your nonce.
* **Turbo:** who is asked while clicking a link gets the check as a page of its own.

```
bin/rails scraper_check:update_lists                 download the address lists now
bin/rails "scraper_check:explain[203.0.113.9]"       would this address be asked, and why?
bin/rails scraper_check:report                       who was asked, day by day
bin/rails "scraper_check:kept_about[203.0.113.9]"    what is kept about somebody. scraper_check:forget takes it away
```

For robots.txt: `ScraperCheck::OnRails.checker.robots_lines.join("\n")` asks the AI crawlers to stay out.

## Settings and the rest

[Every setting](https://github.com/JDODER260/scraper-check-ruby#settings) is explained at scraper-check, which holds all the rules.

* Your server sends nothing about your visitors to anybody. Only who is asked meets the provider, who then sees their address and browser.
  [Words for your privacy policy](https://jdoder260.github.io/django-scraper-check/legal/).
* **Not in this version**, but in [the one for Django](https://github.com/JDODER260/django-scraper-check): learning from your own visits, and admin pages.
* A scraper that runs a real browser on a home connection and reads slowly gets in. This makes copying a whole site slow and dear, not impossible.

## Use at your own risk

This comes as it is, with no warranty. You are responsible for your own site and for keeping to the laws that apply to it. As far as the law allows, the
authors aren't liable for anything that comes from using it. [The whole notice](https://github.com/JDODER260/rails-scraper-check/blob/main/DISCLAIMER.md).

[MIT](https://github.com/JDODER260/rails-scraper-check/blob/main/LICENSE). This project has nothing to do with Cloudflare, hCaptcha, Google or any other company named here.
