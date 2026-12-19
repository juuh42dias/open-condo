class CreateVehicles < ActiveRecord::Migration[7.2]
  def change
    create_table :vehicles do |t|
      t.references :unit, null: false, foreign_key: true
      t.references :user, null: false, foreign_key: true
      t.string :make, null: false
      t.string :model, null: false
      t.string :color, null: false
      t.string :license_plate, null: false
      t.string :vehicle_type, null: false, default: "car"
      t.string :parking_spot
      t.string :permit_status, null: false, default: "pending"
      t.date :permit_expires_on
      t.text :notes

      t.timestamps
    end

    add_index :vehicles, :license_plate, unique: true
    add_index :vehicles, :permit_status
  end
end
