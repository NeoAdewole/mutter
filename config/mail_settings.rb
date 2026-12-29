# Outgoing mail in production, taken from the host's environment. Kept in config/ because
# config/environments/production.rb needs it while the app boots, before autoloading.
#
#   APP_HOST        the site's public hostname, used in emailed links (Render's own is the fallback)
#   MAIL_FROM       sender, e.g. "Mutter <hello@your-domain>"
#   SMTP_ADDRESS    mail server; SMTP_PORT (587), SMTP_USERNAME and SMTP_PASSWORD go with it
module MailSettings
  module_function

  def url_options(env = ENV)
    { host: env['APP_HOST'].presence || env['RENDER_EXTERNAL_HOSTNAME'].presence || 'localhost', protocol: 'https' }
  end

  def smtp(env = ENV)
    return {} if env['SMTP_ADDRESS'].blank?

    settings = { address: env['SMTP_ADDRESS'], port: Integer(env['SMTP_PORT'].presence || 587),
                 enable_starttls_auto: true, open_timeout: 5, read_timeout: 10 }
    return settings if env['SMTP_USERNAME'].blank?

    settings.merge(user_name: env['SMTP_USERNAME'], password: env['SMTP_PASSWORD'], authentication: :plain)
  end

  def from(env = ENV)
    env['MAIL_FROM'].presence || 'Mutter <no-reply@localhost>'
  end
end
