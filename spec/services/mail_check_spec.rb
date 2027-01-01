require 'rails_helper'

# Delivery itself always goes to the test mailbox here; delivery_method only tells MailCheck what to report.
RSpec.describe MailCheck do
  let(:smtp_env) do
    { 'SMTP_ADDRESS' => 'smtp.mail.example', 'SMTP_PORT' => '2525', 'SMTP_USERNAME' => 'mutter',
      'SMTP_PASSWORD' => 'test-password', 'MAIL_FROM' => 'Mutter <hello@mutter.example>' }
  end

  def check(to: 'someone@example.com', env: smtp_env, delivery_method: :smtp)
    described_class.new(to, env: env, delivery_method: delivery_method).call
  end

  it 'sends one message from MAIL_FROM and names the server, without the credentials' do
    report = check

    expect(ActionMailer::Base.deliveries.map(&:to)).to eq([['someone@example.com']])
    expect(ActionMailer::Base.deliveries.last.from).to eq(['hello@mutter.example'])
    expect(report).to include('smtp.mail.example:2525', 'someone@example.com')
    expect(report).not_to include('test-password')
  end

  it 'says where to read the message when it was only saved locally' do
    expect(check(env: {}, delivery_method: :letter_opener_web)).to include('not sent', '/letter_opener')
  end

  it 'warns when MAIL_FROM is missing, since providers refuse an unverified sender' do
    expect(check(env: smtp_env.except('MAIL_FROM'))).to include('MAIL_FROM is not set')
  end

  it 'refuses without a recipient' do
    expect { check(to: ' ') }.to raise_error(MailCheck::Failed, /TO=/)
    expect(ActionMailer::Base.deliveries).to be_empty
  end

  it 'refuses when mail would go over SMTP but no server is named' do
    expect { check(env: {}) }.to raise_error(MailCheck::Failed, /SMTP_ADDRESS/)
    expect(ActionMailer::Base.deliveries).to be_empty
  end

  it 'reports what the server said when sending fails' do
    allow_any_instance_of(Mail::TestMailer).to receive(:deliver!).and_raise(SocketError, 'name not known')

    expect { check }.to raise_error(MailCheck::Failed, /smtp\.mail\.example:2525.*SocketError: name not known/m)
  end
end
