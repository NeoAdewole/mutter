# When a provider has vouched for a member's email address. Only such an address may be used to
# link a new provider sign-in to the account.
class AddEmailVerifiedAtToUsers < ActiveRecord::Migration[7.2]
  def up
    add_column :users, :email_verified_at, :datetime

    # Accounts created by a provider (never given a password) got their address from it.
    # Anything else stays unproven until its owner connects or signs in with a provider.
    execute <<~SQL.squish
      UPDATE users SET email_verified_at = CURRENT_TIMESTAMP
      WHERE password_set = FALSE
        AND email NOT LIKE '%@users.mutter.local'
        AND EXISTS (SELECT 1 FROM identities
                    WHERE identities.user_id = users.id
                      AND identities.provider IN ('google_oauth2', 'github', 'twitch', 'discord'))
    SQL
  end

  def down
    remove_column :users, :email_verified_at
  end
end
