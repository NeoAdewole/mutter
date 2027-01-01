# Sends one email to prove the mail setup works (bin/rails mail:test). Never prints the username or password.
class MailCheck
  class Failed < StandardError; end

  def initialize(to, env: ENV, delivery_method: ActionMailer::Base.delivery_method)
    @to = to.to_s.strip
    @env = env
    @delivery_method = delivery_method
  end

  # Returns what happened, in words; raises Failed when nothing was sent.
  def call
    refuse_what_cannot_work
    deliver
    report
  end

  private

  attr_reader :to, :env, :delivery_method

  def refuse_what_cannot_work
    raise Failed, 'Say who to send it to: bin/rails mail:test TO=you@example.com' if to.empty?
    raise Failed, 'SMTP_ADDRESS is not set, so there is no mail server to send through.' if smtp? && server.empty?
  end

  def deliver
    message = ActionMailer::Base.mail(from: MailSettings.from(env), to: to, subject: 'Mutter test email',
                                      body: "This is a test email from Mutter (#{Rails.env}). Mail delivery works.")
    message.message.raise_delivery_errors = true
    message.deliver_now
  rescue StandardError => e
    raise Failed, "Not sent#{" through #{server_name}" if smtp?}. #{e.class}: #{e.message}"
  end

  def report
    return 'Saved, not sent: read it at http://localhost:3000/letter_opener (SMTP_ADDRESS is not set).' if delivery_method == :letter_opener_web
    return "Handed to the #{delivery_method} delivery method." unless smtp?

    ["#{server_name} accepted the message for #{to}, from #{MailSettings.from(env)}.",
     ('MAIL_FROM is not set; most providers refuse or drop mail from an unverified sender.' if env['MAIL_FROM'].blank?)].compact.join("\n")
  end

  def smtp?
    delivery_method == :smtp
  end

  def server
    MailSettings.smtp(env)
  end

  def server_name
    "#{server[:address]}:#{server[:port]}"
  end
end
