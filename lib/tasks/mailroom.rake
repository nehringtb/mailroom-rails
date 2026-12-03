namespace :mailroom do
  desc "Import people from a People.txt-style file (first,last,email,id_number,box_number per line)"
  task :import_people, [ :path ] => :environment do |_, args|
    abort "Usage: bin/rails 'mailroom:import_people[path/to/People.txt]'" if args[:path].blank?
    result = File.open(args[:path], "r:UTF-8") { |io| PeopleImport.new(io).call }
    puts "#{result.created} added, #{result.updated} updated, #{result.skipped} skipped"
    result.errors.each { |e| puts "  #{e}" }
  end

  desc "Copy data from the original Java app's SQLite database (mailroom.db) into this app"
  task :import_legacy, [ :path ] => :environment do |_, args|
    abort "Usage: bin/rails 'mailroom:import_legacy[path/to/mailroom.db]'" if args[:path].blank?
    LegacyImport.new(args[:path]).call
  end
end
