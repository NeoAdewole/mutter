require 'rails_helper'

RSpec.describe 'The account area', type: :request do
  let(:user) { create(:user) }

  def tabs
    html.css('nav[aria-label="Account"] a')
  end

  describe 'signed in' do
    before { sign_in_as(user) }

    it 'has the same three tabs on every page of it, marking the one you are on' do
      { edit_registration_path => 'Profile', edit_password_path => 'Password', connections_path => 'Connected accounts' }
        .each do |path, current|
          get path

          expect(tabs.map { |tab| tab.text.strip }).to eq(['Profile', 'Password', 'Connected accounts'])
          expect(tabs.select { |tab| tab['aria-current'] == 'page' }.map { |tab| tab.text.strip }).to eq([current])
        end
    end

    it 'keeps connections on their own tab rather than under the profile form' do
      get edit_registration_path
      expect(html.at_css('form[action*="connect=true"]')).to be_nil

      get connections_path
      expect(html.at_css('form[action="/auth/github?connect=true"]')).to be_present
      expect(html.at_css('main input[name="user[email]"]')).to be_nil
    end

    it 'is reachable from the account menu' do
      get root_path

      menu = html.at_css('[data-account-menu] + ul')
      expect(menu.css('a').map { |a| a['href'] }).to include(edit_registration_path, connections_path, edit_password_path)
    end
  end

  it 'asks a visitor to log in before showing connections' do
    get connections_path

    expect(response).to redirect_to(new_session_path)
  end
end
