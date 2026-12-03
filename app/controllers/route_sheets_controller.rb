# "Print Route": delivery sheets for packages still waiting to go out,
# grouped by route, then stop (in route order), sorted by last name.
class RouteSheetsController < ApplicationController
  def new
    @routes = Route.ordered.includes(:stops)
    @unrouted_count = Package.awaiting_delivery.joins(:stop).where(stops: { route_id: nil }).count
  end

  def show
    @date = Date.current
    @routes = Route.where(id: Array(params[:route_ids])).ordered.includes(:stops).to_a
    @include_unrouted = params[:unrouted] == "1"
    if @routes.empty? && !@include_unrouted
      redirect_to new_route_sheet_path, alert: "Select at least one route to print."
      return
    end
    packages = Package.awaiting_delivery.includes(:courier).by_name.group_by(&:stop_id)
    @sections = @routes.map { |r| [ r.name, r.stops.map { |s| [ s, packages.fetch(s.id, []) ] } ] }
    if @include_unrouted
      @sections << [ "Not on a route", Stop.unrouted.ordered.map { |s| [ s, packages.fetch(s.id, []) ] } ]
    end
    @sections.each { |section| section[1].reject! { |_, pkgs| pkgs.empty? } }
    @package_ids = @sections.flat_map { |_, stops| stops.flat_map { |_, pkgs| pkgs.map(&:id) } }
  end

  # Optional: after the run, mark everything on the printed sheet as delivered to its stop.
  def create
    count = Package.awaiting_delivery.where(id: Array(params[:package_ids])).update_all(at_stop: true, updated_at: Time.current)
    redirect_to packages_path(status: "at_stop"), notice: "Marked #{count} #{"package".pluralize(count)} as at stop."
  end
end
