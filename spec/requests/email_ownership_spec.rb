require 'rails_helper'

# A provider sign-in may only be linked to an existing account by email when that account's
# address has been proven. Otherwise whoever registered it first would share the account.
RSpec.describe 'Linking a provider sign-in by email', type: :request do
  def arrive_from(provider, email: 'owner@example.com', uid: 'uid-1')
    mock_provider_auth(provider: provider, uid: uid, email: email, nickname: 'owner', name: 'Real Owner')
    get "/auth/#{provider}/callback"
  end

  describe 'an account somebody registered with that address, never proven' do
    let!(:squatter) { create(:user, email: 'owner@example.com') }

    it 'is not entered, and nothing is linked to it' do
      expect { arrive_from('google_oauth2') }.not_to(change { [User.count, Identity.count] })

      expect(session[:user_id]).to be_nil
      expect(response).to redirect_to(new_session_path)
      expect(flash[:alert]).to include('already uses that email address', 'connect Google')
    end

    it 'is not proven by being signed in to with its password' do
      sign_in_as(squatter)
      delete session_path

      arrive_from('google_oauth2')
      expect(session[:user_id]).to be_nil
    end

    it 'gets the same answer when new sign-ups are paused' do
      SiteSetting.update_values('signups_enabled' => 'false')

      arrive_from('github')
      expect(flash[:alert]).to include('already uses that email address')
    end
  end

  describe 'an account whose address a provider vouched for' do
    it 'accepts another provider with the same address' do
      arrive_from('google_oauth2')
      owner = User.find_by!(email: 'owner@example.com')
      expect(owner).to be_email_verified
      delete session_path

      expect { arrive_from('github', uid: 'gh-9') }.to change(Identity, :count).by(1)
      expect(session[:user_id]).to eq(owner.id)
    end

    it 'loses that standing when the address is changed by hand' do
      arrive_from('google_oauth2')
      patch registration_path, params: { user: { email: 'someone-else@example.com' } }

      expect(User.find_by!(email: 'someone-else@example.com')).not_to be_email_verified
    end
  end

  describe 'proving an address by connecting a provider while signed in' do
    let!(:member) { create(:user, email: 'owner@example.com') }

    before { sign_in_as(member) }

    it 'works when the provider reports the same address' do
      mock_provider_auth(provider: 'google_oauth2', uid: 'g-1', email: 'Owner@Example.com ')
      post '/auth/google_oauth2?connect=true'
      follow_redirect!

      expect(member.reload).to be_email_verified
    end

    it 'does nothing when the provider reports a different one' do
      mock_provider_auth(provider: 'google_oauth2', uid: 'g-1', email: 'other@example.com')
      post '/auth/google_oauth2?connect=true'
      follow_redirect!

      expect(member.identities.count).to eq(1)
      expect(member.reload).not_to be_email_verified
    end
  end

  it 'proves the address of an older account when its owner comes back with the same provider' do
    member = create(:user, email: 'owner@example.com')
    create(:identity, user: member, provider: 'github', uuid: 'gh-old')

    arrive_from('github', uid: 'gh-old')

    expect(member.reload).to be_email_verified
  end

  it 'never takes the word of a provider that does not verify addresses' do
    create(:user, email: 'owner@example.com', email_verified_at: Time.current)
    auth = mock_provider_auth(provider: 'twitter2', uid: 'tw-1', email: 'owner@example.com')

    expect { User.find_or_create_from_auth_hash(auth) }.to raise_error(User::UnprovenEmail)
    expect(Identity.count).to eq(0)
  end
end
