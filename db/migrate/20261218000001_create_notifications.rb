class CreateNotifications < ActiveRecord::Migration[7.2]
  def change
    create_table :notifications do |t|
      t.references :user, null: false, foreign_key: true
      t.string :title, null: false
      t.text :body
      t.string :link
      t.string :category, null: false, default: "general"
      t.datetime :read_at

      t.timestamps
    end

    add_index :notifications, :read_at
    add_index :notifications, :category
    add_index :notifications, %i[user_id read_at]
  end
end
