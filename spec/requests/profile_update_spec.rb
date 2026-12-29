require 'rails_helper'

RSpec.describe 'Updating your profile', type: :request do
  let!(:user) { create(:user) }
  let!(:other) { create(:user) }

  before { sign_in_as(user) }

  it 'shows what went wrong on the profile form, not the sign-up form' do
    patch registration_path, params: { user: { email: other.email, firstname: 'Kept' } }

    expect(response).to have_http_status(422)
    expect(html.at_css('h1').text).to include('Update profile')
    expect(response.body).to include('Email has already been taken')
    expect(html.at_css('input[name="user[firstname]"]')['value']).to eq('Kept')
    expect(html.at_css('input[name="user[password]"]')).to be_nil
  end
end
