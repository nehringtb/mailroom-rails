# Route maker / manager: a route is an ordered list of stops.
class RoutesController < ApplicationController
  require_admin
  before_action :set_route, only: %i[edit update destroy]

  def index
    @routes = Route.ordered.includes(:stops)
    @unrouted = Stop.active.unrouted.ordered
  end

  def new
    @route = Route.new
    load_stops
  end

  def create
    @route = Route.new(route_params)
    if save_with_stops
      redirect_to routes_path, notice: "Route #{@route.name} created."
    else
      load_stops
      render :new, status: :unprocessable_entity
    end
  end

  def edit
    load_stops
  end

  def update
    @route.assign_attributes(route_params)
    if save_with_stops
      redirect_to routes_path, notice: "Route #{@route.name} saved."
    else
      load_stops
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    @route.destroy!
    redirect_to routes_path, notice: "Route #{@route.name} deleted; its stops are now unassigned."
  end

  private

  def set_route
    @route = Route.find(params[:id])
  end

  def route_params
    params.expect(route: [ :name ])
  end

  # Stops in this route first (in order), then stops on no route, then stops on other routes.
  def load_stops
    @stops = Stop.active.includes(:route).sort_by do |s|
      rank = s.route_id && s.route_id == @route.id ? 0 : (s.route_id.nil? ? 1 : 2)
      [ rank, s.route_order, s.name.downcase ]
    end
  end

  # params[:stops] = { stop_id => { "included" => "1", "route_order" => "3" } }
  def save_with_stops
    selections = params.fetch(:stops, {}).to_unsafe_h.keys.index_with do |id|
      params[:stops].fetch(id).permit(:included, :route_order).to_h
    end
    Route.transaction do
      @route.save!
      selections.each do |stop_id, sel|
        stop = Stop.find(stop_id)
        if sel["included"] == "1"
          stop.update!(route: @route, route_order: sel["route_order"].to_i)
        elsif stop.route_id == @route.id
          stop.update!(route: nil, route_order: 0)
        end
      end
    end
    true
  rescue ActiveRecord::RecordInvalid
    false
  end
end
