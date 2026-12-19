class CreateMaintenanceComments < ActiveRecord::Migration[7.2]
  def change
    create_table :maintenance_comments do |t|
      t.references :maintenance_request, null: false, foreign_key: true
      t.references :user, null: false, foreign_key: true
      t.text :body, null: false
      t.boolean :internal, null: false, default: false

      t.timestamps
    end
  end
end
