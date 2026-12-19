class CreateExpenses < ActiveRecord::Migration[7.2]
  def change
    create_table :expenses do |t|
      t.references :building, null: false, foreign_key: true
      t.references :user, null: false, foreign_key: true
      t.string :category, null: false, default: "other"
      t.string :vendor
      t.string :description, null: false
      t.decimal :amount, precision: 10, scale: 2, null: false
      t.date :spent_on, null: false
      t.string :status, null: false, default: "paid"
      t.string :invoice_number

      t.timestamps
    end

    add_index :expenses, :category
    add_index :expenses, :spent_on
    add_index :expenses, :status
  end
end
