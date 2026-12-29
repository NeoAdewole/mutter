require 'rails_helper'

# config/cable.yml for production must not depend on a service the host may not have.
RSpec.describe 'Production Action Cable configuration' do
  def production_adapter(redis_url)
    allow(ENV).to receive(:[]).and_call_original
    allow(ENV).to receive(:[]).with('REDIS_URL').and_return(redis_url)
    source = ERB.new(Rails.root.join('config/cable.yml').read).result
    YAML.safe_load(source).fetch('production').fetch('adapter')
  end

  it 'needs no Redis when none is provided' do
    expect(production_adapter(nil)).to eq('async')
  end

  it 'uses Redis when its address is given' do
    expect(production_adapter('redis://cache.internal:6379/1')).to eq('redis')
  end
end
