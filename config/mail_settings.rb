# Outgoing mail, taken from the environment. Kept in config/ because the files in
# config/environments need it while the app boots, before autoloading.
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

  # Development keeps mail on this machine (read it at /letter_opener) unless SMTP_ADDRESS asks for a real send.
  def development_delivery(env = ENV)
    server = smtp(env)
    return { delivery_method: :letter_opener_web } if server.empty?

    { delivery_method: :smtp, smtp_settings: server }
  end

  def from(env = ENV)
    env['MAIL_FROM'].presence || 'Mutter <no-reply@localhost>'
  end
end
