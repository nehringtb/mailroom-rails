require "test_helper"

class MailroomFlowsTest < ActionDispatch::IntegrationTest
  test "pages require login" do
    get packages_path
    assert_redirected_to new_session_path
  end

  test "wrong password and inactive accounts can't log in" do
    log_in_as users(:staff), password: "nope"
    assert_response :unprocessable_entity
    log_in_as users(:former)
    assert_response :unprocessable_entity
  end

  test "login returns to the page that was asked for" do
    get new_package_path
    log_in_as users(:staff)
    assert_redirected_to new_package_path
  end

  test "scanning a package for an auto-filled person updates their stop" do
    log_in_as users(:staff)
    assert_difference -> { Package.count } => 1, -> { Person.count } => 0 do
      post packages_path, params: { package: {
        tracking_number: "1ZNEW0001", first_name: "Jane", last_name: "Doe", box_number: "101",
        stop_id: stops(:admissions).id, courier_id: couriers(:ups).id, received_on: Date.current,
        person_id: people(:jane).id } }
    end
    package = Package.last
    assert_redirected_to new_package_path(courier_id: couriers(:ups).id, received_on: Date.current)
    assert_equal users(:staff), package.processor
    assert_equal "doej@example.edu", package.email
    assert_equal stops(:admissions), people(:jane).reload.stop
  end

  test "scanning for a new name remembers the person; departments are not remembered" do
    log_in_as users(:staff)
    base = { stop_id: stops(:library).id, courier_id: couriers(:ups).id, received_on: Date.current }
    assert_difference -> { Person.count } => 1 do
      post packages_path, params: { package: base.merge(tracking_number: "TRK-A", first_name: "New", last_name: "Person") }
    end
    assert_no_difference -> { Person.count } do
      post packages_path, params: { package: base.merge(tracking_number: "TRK-B", first_name: "", last_name: "") }
    end
    assert_equal "DEPARTMENT", Package.find_by(tracking_number: "TRK-B").last_name
  end

  test "an invalid scan re-renders and saves nothing" do
    log_in_as users(:staff)
    assert_no_difference [ "Package.count", "Person.count" ] do
      post packages_path, params: { package: { tracking_number: "12", first_name: "New", last_name: "Person",
                                               stop_id: stops(:library).id, courier_id: couriers(:ups).id, received_on: Date.current } }
    end
    assert_response :unprocessable_entity
  end

  test "auto fill lookup returns matching people as JSON" do
    log_in_as users(:staff)
    get people_path(format: :json, first_name: "ja", last_name: "do")
    body = response.parsed_body
    assert_equal 1, body.size
    assert_equal({ "box_number" => "101", "stop_name" => "Library" }, body.first.slice("box_number", "stop_name"))
  end

  test "mail desk bulk update marks packages delivered and picked up" do
    log_in_as users(:staff)
    waiting, delivered = packages(:waiting), packages(:delivered)
    patch bulk_update_packages_path, params: { packages: {
      waiting.id => { at_stop: "1", picked_up: "0" },
      delivered.id => { at_stop: "1", picked_up: "1" } } }
    assert waiting.reload.at_stop?
    assert delivered.reload.picked_up?
    assert_equal Date.current, delivered.picked_up_on
  end

  test "return to sender" do
    log_in_as users(:staff)
    patch mark_returned_package_path(packages(:waiting))
    assert packages(:waiting).reload.returned?
  end

  test "route sheet lists waiting packages by stop and can mark them at stop" do
    log_in_as users(:staff)
    get route_sheet_path(route_ids: [ routes(:north).id ])
    assert_response :success
    assert_select "section.sheet", 1
    assert_select "section.sheet h2", /Library/
    post route_sheet_path, params: { package_ids: [ packages(:waiting).id ] }
    assert packages(:waiting).reload.at_stop?
  end

  test "staff can't reach admin screens" do
    log_in_as users(:staff)
    [ users_path, routes_path, stops_path, couriers_path, new_people_import_path ].each do |path|
      get path
      assert_redirected_to root_path, "expected #{path} to be admin-only"
    end
  end

  test "admin creates an account and can't deactivate themself" do
    log_in_as users(:admin)
    post users_path, params: { user: { username: "NewUser", first_name: "N", last_name: "U", password: "longenough1", password_confirmation: "longenough1", admin: "0", active: "1" } }
    assert User.find_by(username: "newuser")&.authenticate("longenough1")
    patch user_path(users(:admin)), params: { user: { active: "0" } }
    assert_response :unprocessable_entity
    assert users(:admin).reload.active?
  end

  test "admin edits a route's stops and order" do
    log_in_as users(:admin)
    patch route_path(routes(:north)), params: { route: { name: "North" }, stops: {
      stops(:library).id => { included: "0" },
      stops(:sub).id => { included: "1", route_order: "5" } } }
    assert_redirected_to routes_path
    assert_nil stops(:library).reload.route
    assert_equal [ routes(:north), 5 ], [ stops(:sub).reload.route, stops(:sub).route_order ]
  end

  test "admin imports people from an upload" do
    log_in_as users(:admin)
    file = Rack::Test::UploadedFile.new(StringIO.new("Ann,Lee,lee@example.edu,1,9,\n"), "text/plain", original_filename: "People.txt")
    assert_difference -> { Person.count } => 1 do
      post people_import_path, params: { file: file }
    end
    assert_redirected_to people_path
  end
end
