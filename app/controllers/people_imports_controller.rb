class PeopleImportsController < ApplicationController
  require_admin

  def new
  end

  def create
    file = params[:file]
    if file.blank?
      redirect_to new_people_import_path, alert: "Choose a file to import."
      return
    end
    result = PeopleImport.new(file.read.force_encoding("UTF-8").scrub).call
    message = "Import finished: #{result.created} added, #{result.updated} updated, #{result.skipped} skipped."
    flash[:import_errors] = result.errors.first(20) if result.errors.any?
    redirect_to people_path, notice: message
  rescue ActiveRecord::RecordInvalid => e
    redirect_to new_people_import_path, alert: "Import failed: #{e.message}"
  end
end
