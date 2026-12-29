require 'rails_helper'

RSpec.describe 'Where signing in takes you', type: :request do
  let!(:user) { create(:user) }

  it 'goes to the home page when nothing else was asked for' do
    sign_in_as(user)
    expect(response).to redirect_to(root_path)
  end

  it 'returns to the page that asked them to log in, query string and all' do
    get live_chat_path(tab: 'two')
    expect(response).to redirect_to(new_session_path)

    sign_in_as(user)
    expect(response).to redirect_to(live_chat_path(tab: 'two'))
  end

  it 'returns there after signing in with a provider too' do
    get edit_password_path
    mock_provider_auth(email: 'brand-new@example.com')

    get '/auth/developer/callback'

    expect(response).to redirect_to(edit_password_path)
  end

  it 'returns an admin to the admin page they asked for' do
    admin = create(:user, :admin)
    get admin_users_path

    sign_in_as(admin)
    expect(response).to redirect_to(admin_users_path)
  end

  it 'forgets the page once it has been used' do
    get live_chat_path
    sign_in_as(user)
    delete session_path

    sign_in_as(user)
    expect(response).to redirect_to(root_path)
  end

  it 'does not send anyone back to an action that changed something' do
    delete registration_path

    sign_in_as(user)
    expect(response).to redirect_to(root_path)
  end
end
