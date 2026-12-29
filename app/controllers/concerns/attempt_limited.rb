# Caps how often one address may try something (guessing passwords, sending reset emails).
# Counts live in Rails.cache, so a limit applies wherever the cache actually stores things
# (production; in development only with `bin/rails dev:cache` switched on).
module AttemptLimited
  extend ActiveSupport::Concern

  # rate_limit fixes its store when the class loads; this looks Rails.cache up at request time instead.
  class Store
    def increment(...)
      Rails.cache.increment(...)
    end
  end

  class_methods do
    def limit_attempts(to:, within:, only:, back_to:)
      rate_limit to: to, within: within, only: only, store: Store.new, with: lambda {
        redirect_to public_send(back_to), alert: 'Too many attempts. Wait a few minutes, then try again.'
      }
    end
  end
end
