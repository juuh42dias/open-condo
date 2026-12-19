class AddTrackingToMaintenanceRequests < ActiveRecord::Migration[7.2]
  def change
    add_reference :maintenance_requests, :assigned_to, null: true, foreign_key: { to_table: :users }
    add_column :maintenance_requests, :vendor_name, :string
    add_column :maintenance_requests, :estimated_cost, :decimal, precision: 10, scale: 2
    add_column :maintenance_requests, :actual_cost, :decimal, precision: 10, scale: 2
  end
end
