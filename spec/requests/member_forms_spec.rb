require 'rails_helper'

# The app styles forms with Tailwind and DaisyUI. A text box without the "input" class has no
# border or background there, so it can't be seen.
RSpec.describe 'Member forms', type: :request do
  # Classes from Bootstrap, which this app does not load.
  let(:leftovers) { %w[form-control form-label col-auto d-flex input-group btn-danger btn-outline-danger alert-danger] }

  def expect_readable_form
    expect(response).to have_http_status(:ok)
    boxes = html.css('main input[type="text"], main input[type="email"], main input[type="password"]')
    expect(boxes).not_to be_empty
    expect(boxes.map { |box| box['class'].to_s.split }).to all(include('input'))
    expect(html.at_css('main h1')['class'].to_s.split).to include('page-title')
    expect(html.css('main [class]').flat_map { |node| node['class'].split } & leftovers).to be_empty
  end

  it 'shows them when signing up, logging in and asking for a reset' do
    [new_registration_path, new_session_path, new_password_reset_path].each do |path|
      get path
      expect_readable_form
    end
  end

  it 'shows them when choosing a new password from an emailed link' do
    token = create(:user).signed_id(purpose: 'password_reset', expires_in: 15.minutes)

    get edit_password_reset_path(token: token)
    expect_readable_form
  end

  it 'shows them on the profile and password pages' do
    sign_in_as(create(:user))

    [edit_registration_path, edit_password_path].each do |path|
      get path
      expect_readable_form
    end
  end

  it 'marks what went wrong as an error' do
    post registration_path, params: { user: { email: 'not-an-address' } }

    expect(html.at_css('[data-form-errors]')['class']).to include('alert-error')
    # One child, because an alert would set several side by side.
    expect(html.at_css('[data-form-errors]').element_children.map(&:name)).to eq(['ul'])
  end
end
