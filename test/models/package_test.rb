require "test_helper"

class PackageTest < ActiveSupport::TestCase
  def build(**attrs)
    Package.new({ tracking_number: "9400111111111", received_on: Date.current, first_name: "A", last_name: "B",
                  stop: stops(:library), courier: couriers(:ups) }.merge(attrs))
  end

  test "blank names become DEPARTMENT" do
    package = build(first_name: "", last_name: "")
    assert package.save
    assert_equal [ "DEPARTMENT", "DEPARTMENT" ], [ package.first_name, package.last_name ]
  end

  test "one blank name is an error" do
    package = build(first_name: "", last_name: "Smith")
    assert_not package.valid?
    assert package.errors.of_kind?(:first_name, :blank)
  end

  test "tracking number must be at least four characters" do
    assert_not build(tracking_number: "123").valid?
  end

  test "rejects a tracking number already on a package that hasn't been picked up" do
    package = build(tracking_number: packages(:waiting).tracking_number)
    assert_not package.valid?
    assert_match(/already associated/, package.errors[:tracking_number].first)
  end

  test "allows reusing a tracking number once the earlier package was picked up" do
    assert build(tracking_number: packages(:collected).tracking_number).valid?
  end

  test "picking up stamps the date and un-picking clears it" do
    package = packages(:waiting)
    package.update!(picked_up: true)
    assert_equal Date.current, package.picked_up_on
    package.update!(picked_up: false)
    assert_nil package.picked_up_on
  end

  test "status scopes" do
    assert_equal [ packages(:waiting) ], Package.awaiting_delivery.to_a
    assert_equal [ packages(:delivered) ], Package.waiting_at_stop.to_a
    assert_includes Package.with_status("picked_up"), packages(:collected)
    assert_not_includes Package.with_status("open"), packages(:collected)
  end

  test "search combines filters" do
    assert_equal [ packages(:waiting) ], Package.search(q: "doe").to_a
    assert_equal [ packages(:waiting) ], Package.search(q: "1111", stop_id: stops(:library).id).to_a
    assert_empty Package.search(q: "1111", stop_id: stops(:admissions).id)
    assert_equal [ packages(:collected) ],
                 Package.search(status: "all", received_to: (Date.current - 5).to_s).to_a
  end
end
