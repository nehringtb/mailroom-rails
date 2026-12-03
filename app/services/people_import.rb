# Loads the registrar's people extract into the Person table.
#
# Each line is: first,last,email,id_number,box_number[,building]
# (the format the original Java ETL read from People.txt).
# A person matching first name, last name and box number is updated with the
# new email and ID number; anyone else is added. New students go to the first
# "student" stop; everyone else goes to the "unassigned" stop.
class PeopleImport
  Result = Struct.new(:created, :updated, :skipped, :errors, keyword_init: true)

  def initialize(io)
    @io = io
  end

  def call
    result = Result.new(created: 0, updated: 0, skipped: 0, errors: [])
    student_stop = Stop.student_default
    unassigned = Stop.unassigned

    Person.transaction do
      @io.each_line.with_index(1) do |line, lineno|
        line = line.strip
        next if line.empty?

        first, last, email, id_number, box = line.split(",", 6).map { |v| v.to_s.strip }
        if first.blank? || last.blank?
          result.skipped += 1
          result.errors << "Line #{lineno}: missing first or last name"
          next
        end

        person = Person.where("lower(first_name) = ? AND lower(last_name) = ?", first.downcase, last.downcase)
                       .find_by(box_number: box.presence)
        if person
          person.update!(email: email, id_number: id_number)
          result.updated += 1
        else
          person = Person.new(first_name: first, last_name: last, email: email, id_number: id_number, box_number: box)
          person.stop = person.student? ? (student_stop || unassigned) : unassigned
          person.save!
          result.created += 1
        end
      end
    end
    result
  end
end
