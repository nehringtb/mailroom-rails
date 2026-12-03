class PeopleController < ApplicationController
  before_action :set_person, only: %i[edit update]

  def index
    respond_to do |format|
      format.html do
        @query = params[:q].to_s.strip
        scope = Person.includes(:stop).ordered
        if @query.present?
          term = "%#{Person.sanitize_sql_like(@query)}%"
          scope = scope.where("first_name LIKE :t OR last_name LIKE :t OR email LIKE :t OR box_number LIKE :t OR id_number LIKE :t", t: term)
        end
        @total = scope.count
        @people = scope.limit(200)
      end
      # Used by "Auto Fill" on the scan screen.
      format.json do
        people = Person.lookup(params[:first_name].to_s, params[:last_name].to_s).includes(:stop).ordered.limit(25)
        render json: people.map { |p|
          { id: p.id, first_name: p.first_name, last_name: p.last_name, box_number: p.box_number,
            email: p.email, stop_id: p.stop_id, stop_name: p.stop&.name }
        }
      end
    end
  end

  def edit
  end

  def update
    if @person.update(person_params)
      redirect_to people_path(q: @person.last_name), notice: "#{@person.full_name} updated."
    else
      render :edit, status: :unprocessable_entity
    end
  end

  private

  def set_person
    @person = Person.find(params[:id])
  end

  def person_params
    params.expect(person: %i[first_name last_name email id_number box_number stop_id forward_address])
  end
end
