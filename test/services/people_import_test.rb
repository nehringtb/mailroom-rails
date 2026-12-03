require "test_helper"

class PeopleImportTest < ActiveSupport::TestCase
  test "updates matching people and adds new ones on the right stop" do
    input = StringIO.new(<<~TXT)
      Jane,Doe,jane.new@example.edu,900111,101,
      Stu,Dent,dents@#{Person.student_email_domain},900222,3A,
      Fac,Ulty,ulty@example.edu,900333,,

      ,NoFirst,x@example.edu,1,2,
    TXT

    result = PeopleImport.new(input).call

    assert_equal [ 2, 1, 1 ], [ result.created, result.updated, result.skipped ]
    assert_equal "jane.new@example.edu", people(:jane).reload.email
    assert_equal stops(:sub), Person.find_by(last_name: "Dent").stop
    assert_equal stops(:unassigned), Person.find_by(last_name: "Ulty").stop
  end
end
