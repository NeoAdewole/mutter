class SessionsController < ApplicationController
  include AttemptLimited

  limit_attempts to: 10, within: 3.minutes, only: :create, back_to: :new_session_path
  # A provider sends people back without this site's token (OmniAuth guards that round trip itself).
  # Only that address may skip the check: skipping it for the password form allows login CSRF.
  skip_before_action :verify_authenticity_token, only: :omniauth
  # Admins must be able to sign in during maintenance mode to switch it off.
  skip_before_action :enforce_maintenance_mode

  def new
    @user = User.new
  end

  # The password form.
  def create
    return refuse_incomplete_sign_in if params[:user].blank?

    handle_password_login
  end

  # /auth/:provider/callback
  def omniauth
    # A callback address with nothing behind it (a provider that is not set up, or a replayed link).
    return refuse_incomplete_sign_in unless request.env['omniauth.auth']

    connecting_provider? ? handle_provider_connection : handle_omniauth_login
  end

  def destroy
    logout current_user
    redirect_to root_path, notice: 'You have been logged out.'
  end

  private

  def refuse_incomplete_sign_in
    redirect_to new_session_path, alert: 'Sign in could not be completed. Please try again.'
  end

  def handle_password_login
    email_or_username = params[:user][:email]
    @user = User.find_by(email: email_or_username) || User.find_by(username: email_or_username)

    if @user&.authenticate(params[:user][:password])
      return refuse_suspended_login(@user) if @user.suspended?

      redirect_to login(@user), notice: 'Signed in!'
    else
      redirect_to new_session_path, alert: 'Invalid email/username or password.'
    end
  end

  def handle_omniauth_login
    auth = request.env['omniauth.auth']
    return refuse_connect_only_login(auth) if Identity::CONNECT_ONLY_PROVIDERS.include?(auth.provider.to_s)

    return refuse_new_account unless SiteSetting.get('signups_enabled') || User.account_exists_for?(auth)

    user = User.find_or_create_from_auth_hash(auth)
    return redirect_to(root_path, alert: 'Failed to sign in!') unless user.persisted?
    return refuse_suspended_login(user) if user.suspended?

    newly_created = user.previously_new_record?
    destination = login(user)
    provider_name = Identity.label_for(auth.provider)

    # Asked until they give a real address (Twitter never sends one), then not again on later sign-ins.
    if user.placeholder_email?
      redirect_to edit_registration_path,
                  notice: "Signed in with #{provider_name}. Please add an email address to finish setting up your account."
    elsif newly_created
      redirect_to destination,
                  notice: "Welcome! Your account was created using #{provider_name}. " \
                          'You can add a password any time from your account page to also sign in with email and password.'
    else
      redirect_to destination, notice: "Welcome back! Signed in with #{provider_name}."
    end
  end

  # A signed-in user clicking "Connect" for another provider from their
  # profile page (see registrations/edit) -- links that identity to their
  # CURRENT account rather than the usual find-or-create-and-log-in behavior,
  # and never touches who's logged in.
  def handle_provider_connection
    unless user_signed_in?
      redirect_to new_session_path, alert: 'You must be logged in to connect an identity provider.'
      return
    end

    auth = request.env['omniauth.auth']
    provider_name = Identity.label_for(auth.provider)

    case current_user.connect_identity_from_auth_hash(auth)
    when :connected
      sign_in_note = Identity::CONNECT_ONLY_PROVIDERS.include?(auth.provider.to_s) ? '' : ' You can sign in with it too now.'
      redirect_to connection_return_path, notice: "Connected your #{provider_name} account.#{sign_in_note}"
    when :already_connected
      redirect_to connection_return_path, notice: "Your #{provider_name} account is already connected."
    when :conflict
      redirect_to connection_return_path,
                  alert: "That #{provider_name} account is already connected to a different Mutter account."
    end
  end

  def refuse_suspended_login(user)
    reason = user.suspension_reason.presence
    redirect_to new_session_path,
                alert: "This account has been suspended#{": #{reason}" if reason}. Contact a site admin if you think that is a mistake."
  end

  def refuse_new_account
    redirect_to new_session_path, alert: 'New sign-ups are paused right now. If you already have an account, sign in with the method you used before.'
  end

  # YouTube (and any other connect-only provider) must never create or log in an account.
  def refuse_connect_only_login(auth)
    redirect_to new_session_path,
                alert: "#{Identity.label_for(auth.provider)} can only be connected to an account you're already signed in to. " \
                       'Sign in first, then connect it from your profile page.'
  end

  def connecting_provider?
    request.env['omniauth.params'].to_h['connect'] == 'true'
  end

  # Pages that offer a Connect button can ask to be returned to (?return=streaming).
  # Only these known destinations are honored, so the param can't be an open redirect.
  def connection_return_path
    { 'streaming' => live_chat_path }.fetch(request.env['omniauth.params'].to_h['return'], edit_registration_path)
  end
end
