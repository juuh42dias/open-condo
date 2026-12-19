class CreateEvents < ActiveRecord::Migration[7.2]
  def change
    create_table :events do |t|
      t.references :building, null: false, foreign_key: true
      t.references :user, null: false, foreign_key: true
      t.string :title, null: false
      t.text :description
      t.string :location
      t.datetime :starts_at, null: false
      t.datetime :ends_at
      t.integer :capacity
      t.string :category, null: false, default: "community"

      t.timestamps
    end

    add_index :events, :starts_at
    add_index :events, :category

    create_table :event_rsvps do |t|
      t.references :event, null: false, foreign_key: true
      t.references :user, null: false, foreign_key: true
      t.string :status, null: false, default: "going"

      t.timestamps
    end

    add_index :event_rsvps, %i[event_id user_id], unique: true
  end
end
