class StopsController < ApplicationController
  require_admin
  before_action :set_stop, only: %i[edit update]

  def index
    @stops = Stop.includes(:route).order(:name)
  end

  def new
    @stop = Stop.new(route_id: params[:route_id])
  end

  def create
    @stop = Stop.new(stop_params)
    if @stop.save
      redirect_to stops_path, notice: "Stop #{@stop.name} created."
    else
      render :new, status: :unprocessable_entity
    end
  end

  def edit
  end

  def update
    if @stop.update(stop_params)
      redirect_to stops_path, notice: "Stop #{@stop.name} updated."
    else
      render :edit, status: :unprocessable_entity
    end
  end

  private

  def set_stop
    @stop = Stop.find(params[:id])
  end

  def stop_params
    params.expect(stop: %i[name route_id route_order active student])
  end
end
