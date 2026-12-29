# The account area's "Connected accounts" tab: a person sees and disconnects their own.
class IdentitiesController < ApplicationController
  before_action :authenticate_user!

  def index
    @identities = current_user.identities.order(:created_at)
  end

  def destroy
    identity = current_user.identities.find(params[:id])
    label = Identity.label_for(identity.provider)

    unless identity.connect_only? || current_user.can_sign_in_without?(identity)
      return redirect_to connections_path,
                         alert: "#{label} is the only way you can sign in. Add a password or connect another account first, " \
                                'or you would be locked out.'
    end

    identity.destroy!
    redirect_to connections_path, notice: "Disconnected your #{label} account."
  end
end
