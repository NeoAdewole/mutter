require 'rails_helper'

RSpec.describe MailSettings do
  describe '.url_options' do
    it 'builds links to APP_HOST over https' do
      expect(described_class.url_options('APP_HOST' => 'mutter.example', 'RENDER_EXTERNAL_HOSTNAME' => 'x.onrender.com'))
        .to eq(host: 'mutter.example', protocol: 'https')
    end

    it 'falls back to the address Render gives the service' do
      expect(described_class.url_options('RENDER_EXTERNAL_HOSTNAME' => 'x.onrender.com')[:host]).to eq('x.onrender.com')
    end
  end

  describe '.smtp' do
    it 'changes nothing when no mail server is named' do
      expect(described_class.smtp({})).to eq({})
    end

    it 'signs in to the named server, with short timeouts so a request cannot hang' do
      settings = described_class.smtp('SMTP_ADDRESS' => 'smtp.mail.example', 'SMTP_USERNAME' => 'mutter',
                                      'SMTP_PASSWORD' => 'test-password')

      expect(settings).to include(address: 'smtp.mail.example', port: 587, user_name: 'mutter', password: 'test-password',
                                  authentication: :plain, enable_starttls_auto: true, open_timeout: 5, read_timeout: 10)
    end

    it 'does not try to sign in to a server given no username' do
      expect(described_class.smtp('SMTP_ADDRESS' => 'relay.internal', 'SMTP_PORT' => '25'))
        .to include(port: 25).and(satisfy { |settings| !settings.key?(:authentication) })
    end
  end

  describe '.development_delivery' do
    it 'keeps mail on this machine when no mail server is named' do
      expect(described_class.development_delivery({})).to eq(delivery_method: :letter_opener_web)
    end

    it 'sends for real, the same way production does, when SMTP_ADDRESS is set' do
      env = { 'SMTP_ADDRESS' => 'smtp.mail.example', 'SMTP_PORT' => '2525' }

      expect(described_class.development_delivery(env))
        .to eq(delivery_method: :smtp, smtp_settings: described_class.smtp(env))
    end
  end

  describe '.from' do
    it 'is MAIL_FROM when given' do
      expect(described_class.from('MAIL_FROM' => 'Mutter <hello@mutter.example>')).to eq('Mutter <hello@mutter.example>')
    end

    it 'never falls back to the Rails placeholder' do
      expect(described_class.from({})).not_to include('from@example.com')
    end
  end
end
