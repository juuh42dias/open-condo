# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[8.1].define(version: 2026_12_18_000010) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_catalog.plpgsql"

  create_table "active_storage_attachments", force: :cascade do |t|
    t.string "name", null: false
    t.string "record_type", null: false
    t.bigint "record_id", null: false
    t.bigint "blob_id", null: false
    t.datetime "created_at", null: false
    t.index ["blob_id"], name: "index_active_storage_attachments_on_blob_id"
    t.index ["record_type", "record_id", "name", "blob_id"], name: "index_active_storage_attachments_uniqueness", unique: true
  end

  create_table "active_storage_blobs", force: :cascade do |t|
    t.string "key", null: false
    t.string "filename", null: false
    t.string "content_type"
    t.text "metadata"
    t.string "service_name", null: false
    t.bigint "byte_size", null: false
    t.string "checksum"
    t.datetime "created_at", null: false
    t.index ["key"], name: "index_active_storage_blobs_on_key", unique: true
  end

  create_table "active_storage_variant_records", force: :cascade do |t|
    t.bigint "blob_id", null: false
    t.string "variation_digest", null: false
    t.index ["blob_id", "variation_digest"], name: "index_active_storage_variant_records_uniqueness", unique: true
  end

  create_table "board_comments", force: :cascade do |t|
    t.bigint "board_post_id", null: false
    t.bigint "user_id", null: false
    t.text "body", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["board_post_id"], name: "index_board_comments_on_board_post_id"
    t.index ["user_id"], name: "index_board_comments_on_user_id"
  end

  create_table "board_posts", force: :cascade do |t|
    t.bigint "building_id", null: false
    t.bigint "user_id", null: false
    t.string "title", null: false
    t.text "body", null: false
    t.string "category", default: "discussion", null: false
    t.boolean "pinned", default: false, null: false
    t.integer "board_comments_count", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["building_id"], name: "index_board_posts_on_building_id"
    t.index ["category"], name: "index_board_posts_on_category"
    t.index ["pinned"], name: "index_board_posts_on_pinned"
    t.index ["user_id"], name: "index_board_posts_on_user_id"
  end

  create_table "buildings", force: :cascade do |t|
    t.string "name"
    t.string "address"
    t.text "description"
    t.integer "total_units"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "common_areas", force: :cascade do |t|
    t.string "name"
    t.string "description"
    t.integer "capacity"
    t.decimal "hourly_rate"
    t.bigint "building_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["building_id"], name: "index_common_areas_on_building_id"
  end

  create_table "documents", force: :cascade do |t|
    t.string "title", null: false
    t.text "description"
    t.string "category", default: "other", null: false
    t.bigint "building_id"
    t.bigint "user_id", null: false
    t.datetime "published_at"
    t.string "external_url"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["building_id"], name: "index_documents_on_building_id"
    t.index ["category"], name: "index_documents_on_category"
    t.index ["published_at"], name: "index_documents_on_published_at"
    t.index ["user_id"], name: "index_documents_on_user_id"
  end

  create_table "event_rsvps", force: :cascade do |t|
    t.bigint "event_id", null: false
    t.bigint "user_id", null: false
    t.string "status", default: "going", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["event_id", "user_id"], name: "index_event_rsvps_on_event_id_and_user_id", unique: true
    t.index ["event_id"], name: "index_event_rsvps_on_event_id"
    t.index ["user_id"], name: "index_event_rsvps_on_user_id"
  end

  create_table "events", force: :cascade do |t|
    t.bigint "building_id", null: false
    t.bigint "user_id", null: false
    t.string "title", null: false
    t.text "description"
    t.string "location"
    t.datetime "starts_at", null: false
    t.datetime "ends_at"
    t.integer "capacity"
    t.string "category", default: "community", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["building_id"], name: "index_events_on_building_id"
    t.index ["category"], name: "index_events_on_category"
    t.index ["starts_at"], name: "index_events_on_starts_at"
    t.index ["user_id"], name: "index_events_on_user_id"
  end

  create_table "expenses", force: :cascade do |t|
    t.bigint "building_id", null: false
    t.bigint "user_id", null: false
    t.string "category", default: "other", null: false
    t.string "vendor"
    t.string "description", null: false
    t.decimal "amount", precision: 10, scale: 2, null: false
    t.date "spent_on", null: false
    t.string "status", default: "paid", null: false
    t.string "invoice_number"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["building_id"], name: "index_expenses_on_building_id"
    t.index ["category"], name: "index_expenses_on_category"
    t.index ["spent_on"], name: "index_expenses_on_spent_on"
    t.index ["status"], name: "index_expenses_on_status"
    t.index ["user_id"], name: "index_expenses_on_user_id"
  end

  create_table "maintenance_comments", force: :cascade do |t|
    t.bigint "maintenance_request_id", null: false
    t.bigint "user_id", null: false
    t.text "body", null: false
    t.boolean "internal", default: false, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["maintenance_request_id"], name: "index_maintenance_comments_on_maintenance_request_id"
    t.index ["user_id"], name: "index_maintenance_comments_on_user_id"
  end

  create_table "maintenance_requests", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.bigint "unit_id", null: false
    t.string "title"
    t.text "description"
    t.string "priority"
    t.string "status"
    t.datetime "completed_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "category"
    t.bigint "assigned_to_id"
    t.string "vendor_name"
    t.decimal "estimated_cost", precision: 10, scale: 2
    t.decimal "actual_cost", precision: 10, scale: 2
    t.index ["assigned_to_id"], name: "index_maintenance_requests_on_assigned_to_id"
    t.index ["category"], name: "index_maintenance_requests_on_category"
    t.index ["unit_id"], name: "index_maintenance_requests_on_unit_id"
    t.index ["user_id"], name: "index_maintenance_requests_on_user_id"
  end

  create_table "notices", force: :cascade do |t|
    t.string "title"
    t.text "content"
    t.bigint "user_id", null: false
    t.bigint "building_id", null: false
    t.string "priority"
    t.datetime "published_at"
    t.datetime "expires_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["building_id"], name: "index_notices_on_building_id"
    t.index ["user_id"], name: "index_notices_on_user_id"
  end

  create_table "notifications", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.string "title", null: false
    t.text "body"
    t.string "link"
    t.string "category", default: "general", null: false
    t.datetime "read_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["category"], name: "index_notifications_on_category"
    t.index ["read_at"], name: "index_notifications_on_read_at"
    t.index ["user_id", "read_at"], name: "index_notifications_on_user_id_and_read_at"
    t.index ["user_id"], name: "index_notifications_on_user_id"
  end

  create_table "owners", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.text "units_owned"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id"], name: "index_owners_on_user_id"
  end

  create_table "ownerships", force: :cascade do |t|
    t.bigint "owner_id", null: false
    t.bigint "unit_id", null: false
    t.decimal "ownership_percentage"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["owner_id"], name: "index_ownerships_on_owner_id"
    t.index ["unit_id"], name: "index_ownerships_on_unit_id"
  end

  create_table "packages", force: :cascade do |t|
    t.bigint "unit_id", null: false
    t.string "recipient_name", null: false
    t.string "sender"
    t.string "carrier"
    t.string "tracking_code"
    t.string "status", default: "received", null: false
    t.datetime "received_at"
    t.datetime "notified_at"
    t.datetime "picked_up_at"
    t.text "notes"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["status"], name: "index_packages_on_status"
    t.index ["tracking_code"], name: "index_packages_on_tracking_code"
    t.index ["unit_id"], name: "index_packages_on_unit_id"
  end

  create_table "payments", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.bigint "unit_id", null: false
    t.decimal "amount"
    t.string "payment_type"
    t.date "due_date"
    t.datetime "paid_at"
    t.string "status"
    t.string "description"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["unit_id"], name: "index_payments_on_unit_id"
    t.index ["user_id"], name: "index_payments_on_user_id"
  end

  create_table "poll_options", force: :cascade do |t|
    t.bigint "poll_id", null: false
    t.string "text", null: false
    t.integer "votes_count", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["poll_id"], name: "index_poll_options_on_poll_id"
  end

  create_table "polls", force: :cascade do |t|
    t.bigint "building_id", null: false
    t.bigint "user_id", null: false
    t.string "title", null: false
    t.text "description"
    t.string "status", default: "open", null: false
    t.datetime "closes_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["building_id"], name: "index_polls_on_building_id"
    t.index ["status"], name: "index_polls_on_status"
    t.index ["user_id"], name: "index_polls_on_user_id"
  end

  create_table "reservations", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.bigint "common_area_id", null: false
    t.datetime "start_time"
    t.datetime "end_time"
    t.string "status"
    t.decimal "total_cost"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["common_area_id"], name: "index_reservations_on_common_area_id"
    t.index ["user_id"], name: "index_reservations_on_user_id"
  end

  create_table "residents", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.bigint "unit_id", null: false
    t.date "move_in_date"
    t.date "move_out_date"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["unit_id"], name: "index_residents_on_unit_id"
    t.index ["user_id"], name: "index_residents_on_user_id"
  end

  create_table "units", force: :cascade do |t|
    t.string "unit_number"
    t.bigint "building_id", null: false
    t.string "unit_type"
    t.integer "bedrooms"
    t.integer "bathrooms"
    t.decimal "area"
    t.string "status"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["building_id"], name: "index_units_on_building_id"
  end

  create_table "users", force: :cascade do |t|
    t.string "name"
    t.string "email", default: "", null: false
    t.string "password_digest"
    t.string "role"
    t.string "phone"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "encrypted_password", default: "", null: false
    t.string "reset_password_token"
    t.datetime "reset_password_sent_at"
    t.datetime "remember_created_at"
    t.string "locale", default: "en-US", null: false
    t.index ["email"], name: "index_users_on_email", unique: true
    t.index ["reset_password_token"], name: "index_users_on_reset_password_token", unique: true
  end

  create_table "vehicles", force: :cascade do |t|
    t.bigint "unit_id", null: false
    t.bigint "user_id", null: false
    t.string "make", null: false
    t.string "model", null: false
    t.string "color", null: false
    t.string "license_plate", null: false
    t.string "vehicle_type", default: "car", null: false
    t.string "parking_spot"
    t.string "permit_status", default: "pending", null: false
    t.date "permit_expires_on"
    t.text "notes"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["license_plate"], name: "index_vehicles_on_license_plate", unique: true
    t.index ["permit_status"], name: "index_vehicles_on_permit_status"
    t.index ["unit_id"], name: "index_vehicles_on_unit_id"
    t.index ["user_id"], name: "index_vehicles_on_user_id"
  end

  create_table "violations", force: :cascade do |t|
    t.bigint "unit_id", null: false
    t.bigint "reported_by_id", null: false
    t.string "title", null: false
    t.text "description", null: false
    t.string "violation_type", default: "other", null: false
    t.string "severity", default: "medium", null: false
    t.string "status", default: "open", null: false
    t.decimal "fine_amount", precision: 10, scale: 2, default: "0.0"
    t.datetime "resolved_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["reported_by_id"], name: "index_violations_on_reported_by_id"
    t.index ["status"], name: "index_violations_on_status"
    t.index ["unit_id"], name: "index_violations_on_unit_id"
    t.index ["violation_type"], name: "index_violations_on_violation_type"
  end

  create_table "visitors", force: :cascade do |t|
    t.string "name"
    t.string "id_number"
    t.string "phone"
    t.date "visit_date"
    t.datetime "visit_time"
    t.bigint "resident_id", null: false
    t.string "purpose"
    t.boolean "approved"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.datetime "approved_at"
    t.datetime "checked_in_at"
    t.datetime "checked_out_at"
    t.index ["resident_id"], name: "index_visitors_on_resident_id"
  end

  create_table "votes", force: :cascade do |t|
    t.bigint "poll_id", null: false
    t.bigint "poll_option_id", null: false
    t.bigint "user_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["poll_id", "user_id"], name: "index_votes_on_poll_id_and_user_id", unique: true
    t.index ["poll_id"], name: "index_votes_on_poll_id"
    t.index ["poll_option_id"], name: "index_votes_on_poll_option_id"
    t.index ["user_id"], name: "index_votes_on_user_id"
  end

  add_foreign_key "active_storage_attachments", "active_storage_blobs", column: "blob_id"
  add_foreign_key "active_storage_variant_records", "active_storage_blobs", column: "blob_id"
  add_foreign_key "board_comments", "board_posts"
  add_foreign_key "board_comments", "users"
  add_foreign_key "board_posts", "buildings"
  add_foreign_key "board_posts", "users"
  add_foreign_key "common_areas", "buildings"
  add_foreign_key "documents", "buildings"
  add_foreign_key "documents", "users"
  add_foreign_key "event_rsvps", "events"
  add_foreign_key "event_rsvps", "users"
  add_foreign_key "events", "buildings"
  add_foreign_key "events", "users"
  add_foreign_key "expenses", "buildings"
  add_foreign_key "expenses", "users"
  add_foreign_key "maintenance_comments", "maintenance_requests"
  add_foreign_key "maintenance_comments", "users"
  add_foreign_key "maintenance_requests", "units"
  add_foreign_key "maintenance_requests", "users"
  add_foreign_key "maintenance_requests", "users", column: "assigned_to_id"
  add_foreign_key "notices", "buildings"
  add_foreign_key "notices", "users"
  add_foreign_key "notifications", "users"
  add_foreign_key "owners", "users"
  add_foreign_key "ownerships", "owners"
  add_foreign_key "ownerships", "units"
  add_foreign_key "packages", "units"
  add_foreign_key "payments", "units"
  add_foreign_key "payments", "users"
  add_foreign_key "poll_options", "polls"
  add_foreign_key "polls", "buildings"
  add_foreign_key "polls", "users"
  add_foreign_key "reservations", "common_areas"
  add_foreign_key "reservations", "users"
  add_foreign_key "residents", "units"
  add_foreign_key "residents", "users"
  add_foreign_key "units", "buildings"
  add_foreign_key "vehicles", "units"
  add_foreign_key "vehicles", "users"
  add_foreign_key "violations", "units"
  add_foreign_key "violations", "users", column: "reported_by_id"
  add_foreign_key "visitors", "residents"
  add_foreign_key "votes", "poll_options"
  add_foreign_key "votes", "polls"
  add_foreign_key "votes", "users"
end
