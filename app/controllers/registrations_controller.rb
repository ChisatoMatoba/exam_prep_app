class RegistrationsController < Devise::RegistrationsController
  def destroy
    reject_owner_self_deletion
    super unless performed?
  end
end
