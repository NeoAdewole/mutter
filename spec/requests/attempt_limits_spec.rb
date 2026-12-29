require 'rails_helper'

# The test cache stores nothing, so these examples count in a real one.
RSpec.describe 'Limits on repeated attempts', type: :request do
  before { allow(Rails).to receive(:cache).and_return(ActiveSupport::Cache::MemoryStore.new) }

  let!(:user) { create(:user) }

  def try_password(password)
    post session_path, params: { user: { email: user.email, password: password } }
  end

  describe 'log in' do
    it 'stops after ten tries, even if the next password is right' do
      10.times { try_password('wrong-guess') }
      expect(flash[:alert]).to eq('Invalid email/username or password.')

      try_password('password123')

      expect(response).to redirect_to(new_session_path)
      expect(flash[:alert]).to include('Too many attempts')
      expect(session[:user_id]).to be_nil
    end

    it 'lets them try again after the wait' do
      11.times { try_password('wrong-guess') }

      travel 4.minutes do
        try_password('password123')
        expect(session[:user_id]).to eq(user.id)
      end
    end

    it 'counts each address separately' do
      11.times { try_password('wrong-guess') }

      post session_path, params: { user: { email: user.email, password: 'password123' } },
                         env: { 'REMOTE_ADDR' => '203.0.113.9' }

      expect(session[:user_id]).to eq(user.id)
    end
  end

  describe 'password reset' do
    it 'sends no more than five emails in a row' do
      expect { 8.times { post password_reset_path, params: { email: user.email } } }
        .to change { ActionMailer::Base.deliveries.count }.by(5)

      expect(flash[:alert]).to include('Too many attempts')
    end
  end
end
