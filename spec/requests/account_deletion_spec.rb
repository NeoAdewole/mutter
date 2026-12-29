require 'rails_helper'

RSpec.describe 'Deleting your own account', type: :request do
  let!(:user) { create(:user, username: 'SamStreams') }

  before { sign_in_as(user) }

  it 'asks for the username and a browser confirmation on the profile page' do
    get edit_registration_path

    form = html.at_css('form[data-delete-account]')
    expect(form['data-turbo-confirm']).to include('cannot be undone')
    expect(form.at_css('input[name="confirm_username"][required]')).to be_present
  end

  it 'deletes nothing without the username' do
    expect { delete registration_path }.not_to change(User, :count)

    expect(response).to redirect_to(edit_registration_path)
    expect(flash[:alert]).to include('type your username')
    expect(session[:user_id]).to eq(user.id)
  end

  it 'deletes nothing when the username is wrong' do
    expect { delete registration_path, params: { confirm_username: 'someone-else' } }.not_to change(User, :count)
  end

  it 'deletes the account when the username matches, ignoring case and stray spaces' do
    expect { delete registration_path, params: { confirm_username: ' samstreams ' } }.to change(User, :count).by(-1)

    expect(response).to redirect_to(root_path)
    expect(session[:user_id]).to be_nil
  end
end
