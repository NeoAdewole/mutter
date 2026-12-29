# The Tweets and Twitter Accounts pages never worked (nothing connected an account or sent a
# tweet) and are replaced by Chorus. Rolling back recreates the empty tables.
class DropTweetTables < ActiveRecord::Migration[7.2]
  def change
    drop_table :tweets do |t|
      t.references :user, null: false, foreign_key: true
      t.references :twitter_account, null: false, foreign_key: true
      t.text :body
      t.datetime :publish_at
      t.string :tweet_id
      t.timestamps
    end

    drop_table :twitter_accounts do |t|
      t.references :user, null: false, foreign_key: true
      t.string :name
      t.string :username
      t.string :image
      t.string :token
      t.string :secret
      t.timestamps
    end
  end
end
