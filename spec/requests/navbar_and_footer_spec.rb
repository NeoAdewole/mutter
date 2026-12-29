require 'rails_helper'

RSpec.describe 'Navbar avatar and footer links', type: :request do
  describe 'the account menu button' do
    it "shows the member's initials and loads no picture from another site" do
      sign_in_as(create(:user, firstname: 'sam', lastname: 'Rivera'))
      get root_path

      button = html.at_css('[data-account-menu]')
      expect(button.text.strip).to eq('SR')
      expect(button['aria-label']).to eq('Account menu')
      expect(button.at_css('img')).to be_nil
      expect(response.body).not_to include('img.daisyui.com/images/stock/photo-1534528741775')
    end

    it 'falls back to the username when there is no name' do
      user = create(:user, username: 'nyx')
      user.update_columns(firstname: '', lastname: '')
      sign_in_as(user)
      get root_path

      expect(html.at_css('[data-account-menu]').text.strip).to eq('N')
    end
  end

  describe 'the footer' do
    it 'links only to full addresses, so none of them lands back on Mutter' do
      get root_path

      hrefs = html.css('footer a').map { |link| link['href'] }
      expect(hrefs).to include('https://discord.gg/kg277Gckwa')
      expect(hrefs).to all(start_with('https://'))
      expect(html.css('footer a[target="_blank"]').map { |link| link['rel'] }).to all(eq('noopener'))
    end
  end
end
