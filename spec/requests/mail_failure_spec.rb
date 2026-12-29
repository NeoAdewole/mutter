require 'rails_helper'

RSpec.describe 'When the mail server is unreachable', type: :request do
  before do
    allow_any_instance_of(ActionMailer::MessageDelivery).to receive(:deliver_now).and_raise(Errno::ECONNREFUSED)
  end

  it 'still creates the account and signs them in' do
    attributes = { email: 'new@example.com', firstname: 'New', lastname: 'Member', username: 'newmember',
                   password: 'password123', password_confirmation: 'password123' }

    expect { post registration_path, params: { user: attributes } }.to change(User, :count).by(1)

    expect(response).to redirect_to(root_path)
    expect(session[:user_id]).to eq(User.last.id)
  end

  it 'answers a password reset request the same way for any address' do
    create(:user, email: 'member@example.com')

    ['member@example.com', 'nobody@example.com'].each do |email|
      post password_reset_path, params: { email: email }

      expect(response).to redirect_to(root_path)
      expect(flash[:notice]).to eq('Check your email to reset your password.')
    end
  end
end
