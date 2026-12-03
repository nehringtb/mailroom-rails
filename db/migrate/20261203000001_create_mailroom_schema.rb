class CreateMailroomSchema < ActiveRecord::Migration[8.1]
  def change
    create_table :users do |t|
      t.string :username, null: false
      t.string :first_name, null: false
      t.string :last_name, null: false
      t.string :password_digest, null: false
      t.boolean :admin, null: false, default: false
      t.boolean :active, null: false, default: true
      t.timestamps
    end
    add_index :users, :username, unique: true

    create_table :routes do |t|
      t.string :name, null: false
      t.timestamps
    end
    add_index :routes, :name, unique: true

    create_table :stops do |t|
      t.string :name, null: false
      t.references :route, foreign_key: true
      t.integer :route_order, null: false, default: 0
      t.boolean :active, null: false, default: true
      t.boolean :student, null: false, default: false
      t.timestamps
    end
    add_index :stops, :name, unique: true

    create_table :couriers do |t|
      t.string :name, null: false
      t.boolean :active, null: false, default: true
      t.timestamps
    end
    add_index :couriers, :name, unique: true

    create_table :people do |t|
      t.string :id_number
      t.string :email
      t.string :first_name, null: false
      t.string :last_name, null: false
      t.string :box_number
      t.references :stop, foreign_key: true
      t.string :forward_address
      t.timestamps
    end
    add_index :people, [ :last_name, :first_name ]

    create_table :packages do |t|
      t.string :tracking_number, null: false
      t.date :received_on, null: false
      t.string :email
      t.string :first_name, null: false
      t.string :last_name, null: false
      t.string :box_number
      t.boolean :at_stop, null: false, default: false
      t.boolean :picked_up, null: false, default: false
      t.date :picked_up_on
      t.boolean :returned, null: false, default: false
      t.references :stop, null: false, foreign_key: true
      t.references :courier, null: false, foreign_key: true
      t.references :processor, foreign_key: { to_table: :users }
      t.references :person, foreign_key: true
      t.timestamps
    end
    add_index :packages, :tracking_number
    add_index :packages, [ :picked_up, :at_stop ]
    add_index :packages, :received_on
  end
end
