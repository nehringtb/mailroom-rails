require "test_helper"

class LegacyImportTest < ActiveSupport::TestCase
  test "copies routes, stops, carriers, accounts, people and packages from the old database" do
    Dir.mktmpdir do |dir|
      path = File.join(dir, "mailroom.db")
      db = SQLite3::Database.new(path)
      db.execute_batch(<<~SQL)
        CREATE TABLE Route (route_id INTEGER PRIMARY KEY, Name varchar(50));
        CREATE TABLE Stop (stop_id INTEGER PRIMARY KEY, Name varchar(50), route_id int, Is_Used BOOLEAN, route_order int, Student BOOLEAN);
        CREATE TABLE Courier (courier_id INTEGER PRIMARY KEY, Name varchar(50), Is_used BOOLEAN);
        CREATE TABLE User (user_id INTEGER PRIMARY KEY, User_Name varchar(50), First_Name varchar(50), Last_Name varchar(50), Password INTEGER, Admin BOOLEAN, Active BOOLEAN);
        CREATE TABLE Person (id INTEGER PRIMARY KEY, ID_Number varchar(50), ASU_Email varchar(50), First_Name varchar(50), Last_Name varchar(50), Number varchar(50), stop_id int, Forward_Address varchar(150));
        CREATE TABLE Package (package_id INTEGER PRIMARY KEY, Tracking_Number varchar(50), Date DATE, ASU_Email varchar(50), First_Name varchar(50), Last_Name varchar(50), Box_Number varchar(50), At_Stop BOOLEAN, Picked_Up BOOLEAN, Pick_Up_Date DATE, stop_id int, courier_id int, processor int, Returned BOOLEAN);
        INSERT INTO Route VALUES (1, 'unassigned'), (2, 'South');
        INSERT INTO Stop VALUES (1, 'Unassigned', 1, 1, 0, 0), (2, 'Gym', 2, 1, 3, 0), (3, 'gym', 2, 0, 4, 0);
        INSERT INTO Courier VALUES (1, 'ups', 1), (2, 'Pony Express', 0);
        INSERT INTO User VALUES (1, 'Clerk', 'C', 'L', 12345, 0, 1);
        INSERT INTO Person VALUES (1, '900', 'p@example.edu', 'Pat', 'Kim', '7', 2, NULL), (2, NULL, NULL, '', 'Blank', NULL, 1, NULL);
        INSERT INTO Package VALUES (1, 'LEGACY1', '2013-05-30', NULL, 'Pat', 'Kim', '7', 1, 1, '5/31/13', 3, 1, 1, 0),
                                   (2, 'LEGACY2', '2013-06-01', NULL, '', '', NULL, 0, 0, NULL, 99, 99, NULL, 0);
      SQL
      db.close

      LegacyImport.new(path, out: StringIO.new).call

      gym = Stop.find_by!(name: "Gym")
      assert_equal "South", gym.route.name
      assert_equal 1, Stop.where("lower(name) = 'gym'").count, "same-name stops are merged"
      assert_not Courier.find_by!(name: "Pony Express").active?
      assert_equal couriers(:ups), Courier.where("lower(name) = 'ups'").sole

      clerk = User.find_by!(username: "clerk")
      assert clerk.active?
      assert_not clerk.admin?

      assert Person.exists?(first_name: "Pat", last_name: "Kim", stop: gym)
      assert_not Person.exists?(last_name: "Blank")

      old = Package.find_by!(tracking_number: "LEGACY1")
      assert_equal [ gym, Date.new(2013, 5, 31), clerk ], [ old.stop, old.picked_up_on, old.processor ]
      dept = Package.find_by!(tracking_number: "LEGACY2")
      assert_equal [ stops(:unassigned), couriers(:unknown), "DEPARTMENT" ], [ dept.stop, dept.courier, dept.last_name ]
    end
  end
end
