require 'rails_helper'

# Forgery protection is off in the test environment, so these examples switch it on.
RSpec.describe 'Cross-site protection on sign-in', type: :request do
  around do |example|
    was = ActionController::Base.allow_forgery_protection
    ActionController::Base.allow_forgery_protection = true
    example.run
  ensure
    ActionController::Base.allow_forgery_protection = was
  end

  let!(:user) { create(:user) }
  let(:credentials) { { user: { email: user.email, password: 'password123' } } }

  it 'refuses a password login that does not carry this site\'s token' do
    post session_path, params: credentials

    expect(response).to have_http_status(422)
    expect(session[:user_id]).to be_nil
  end

  it 'accepts the login form as this site served it' do
    get new_session_path
    token = html.at_css("form[action='#{session_path}'] input[name='authenticity_token']")['value']

    post session_path, params: credentials.merge(authenticity_token: token)

    expect(session[:user_id]).to eq(user.id)
  end

  it 'still accepts a provider sending the person back without a token' do
    mock_provider_auth(email: 'from-provider@example.com')

    post '/auth/developer/callback'

    expect(session[:user_id]).to be_present
  end

  it 'never signs anyone in with a password through a provider callback address' do
    # An unregistered provider, so OmniAuth's test mode has no mock identity to hand over.
    get '/auth/myspace/callback', params: credentials

    expect(session[:user_id]).to be_nil
    expect(response).to redirect_to(new_session_path)
  end
end
