# Whether a member has proven their email address is theirs. Anyone can register with any
# address, so linking a provider sign-in to an account by email is only safe once it is proven.
module EmailOwnership
  extend ActiveSupport::Concern

  # A provider sign-in that would reach an account only by an address nobody has proven.
  UnprovenEmail = Class.new(StandardError)

  included do
    before_save :forget_email_verification,
                if: -> { will_save_change_to_email? && !will_save_change_to_email_verified_at? }
  end

  class_methods do
    # An identity that already has an owner signs in to that owner. Otherwise the address decides,
    # so it must be proven on the account and vouched for by this provider.
    def refuse_unproven_email_match!(auth_hash)
      return if Identity.exists?(provider: auth_hash.provider, uuid: auth_hash.uid)

      email = auth_hash.info.email.presence
      account = email && find_by(email: email)
      return unless account
      return if account.email_verified? && Identity.verifies_email?(auth_hash.provider)

      raise UnprovenEmail
    end
  end

  def email_verified?
    email_verified_at.present?
  end

  # Called when a provider identity is used on this account: if the provider vouches for the
  # very address the account has, the address is proven.
  def confirm_email_from(auth_hash)
    return if email_verified? || !Identity.verifies_email?(auth_hash.provider)
    return unless auth_hash.info.email.to_s.strip.casecmp?(email.to_s)

    update_column(:email_verified_at, Time.current)
  end

  private

  def forget_email_verification
    self.email_verified_at = nil
  end
end
