# The ways a sign-in is turned down. Each sends the visitor back to the log in page with the reason.
module SignInRefusals
  extend ActiveSupport::Concern

  private

  def refuse_incomplete_sign_in
    refuse_sign_in 'Sign in could not be completed. Please try again.'
  end

  def refuse_suspended_login(user)
    reason = user.suspension_reason.presence
    refuse_sign_in "This account has been suspended#{": #{reason}" if reason}. Contact a site admin if you think that is a mistake."
  end

  def refuse_unproven_email(auth)
    refuse_sign_in 'An account already uses that email address. Sign in the way you did before ' \
                   "(or reset its password), then connect #{Identity.label_for(auth.provider)} from Connected accounts."
  end

  def refuse_new_account
    refuse_sign_in 'New sign-ups are paused right now. If you already have an account, sign in with the method you used before.'
  end

  # YouTube (and any other connect-only provider) must never create or log in an account.
  def refuse_connect_only_login(auth)
    refuse_sign_in "#{Identity.label_for(auth.provider)} can only be connected to an account you're already signed in to. " \
                   'Sign in first, then connect it under Connected accounts.'
  end

  def refuse_sign_in(message)
    redirect_to new_session_path, alert: message
  end
end
