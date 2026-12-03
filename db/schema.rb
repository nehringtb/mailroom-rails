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

ActiveRecord::Schema[8.1].define(version: 2026_12_03_000001) do
  create_table "couriers", force: :cascade do |t|
    t.string "name", null: false
    t.boolean "active", default: true, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["name"], name: "index_couriers_on_name", unique: true
  end

  create_table "packages", force: :cascade do |t|
    t.string "tracking_number", null: false
    t.date "received_on", null: false
    t.string "email"
    t.string "first_name", null: false
    t.string "last_name", null: false
    t.string "box_number"
    t.boolean "at_stop", default: false, null: false
    t.boolean "picked_up", default: false, null: false
    t.date "picked_up_on"
    t.boolean "returned", default: false, null: false
    t.integer "stop_id", null: false
    t.integer "courier_id", null: false
    t.integer "processor_id"
    t.integer "person_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["courier_id"], name: "index_packages_on_courier_id"
    t.index ["person_id"], name: "index_packages_on_person_id"
    t.index ["picked_up", "at_stop"], name: "index_packages_on_picked_up_and_at_stop"
    t.index ["processor_id"], name: "index_packages_on_processor_id"
    t.index ["received_on"], name: "index_packages_on_received_on"
    t.index ["stop_id"], name: "index_packages_on_stop_id"
    t.index ["tracking_number"], name: "index_packages_on_tracking_number"
  end

  create_table "people", force: :cascade do |t|
    t.string "id_number"
    t.string "email"
    t.string "first_name", null: false
    t.string "last_name", null: false
    t.string "box_number"
    t.integer "stop_id"
    t.string "forward_address"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["last_name", "first_name"], name: "index_people_on_last_name_and_first_name"
    t.index ["stop_id"], name: "index_people_on_stop_id"
  end

  create_table "routes", force: :cascade do |t|
    t.string "name", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["name"], name: "index_routes_on_name", unique: true
  end

  create_table "stops", force: :cascade do |t|
    t.string "name", null: false
    t.integer "route_id"
    t.integer "route_order", default: 0, null: false
    t.boolean "active", default: true, null: false
    t.boolean "student", default: false, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["name"], name: "index_stops_on_name", unique: true
    t.index ["route_id"], name: "index_stops_on_route_id"
  end

  create_table "users", force: :cascade do |t|
    t.string "username", null: false
    t.string "first_name", null: false
    t.string "last_name", null: false
    t.string "password_digest", null: false
    t.boolean "admin", default: false, null: false
    t.boolean "active", default: true, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["username"], name: "index_users_on_username", unique: true
  end

  add_foreign_key "packages", "couriers"
  add_foreign_key "packages", "people"
  add_foreign_key "packages", "stops"
  add_foreign_key "packages", "users", column: "processor_id"
  add_foreign_key "people", "stops"
  add_foreign_key "stops", "routes"
end
