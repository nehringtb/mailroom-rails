class CouriersController < ApplicationController
  require_admin
  before_action :set_courier, only: %i[edit update]

  def index
    @couriers = Courier.ordered
  end

  def new
    @courier = Courier.new
  end

  def create
    @courier = Courier.new(courier_params)
    if @courier.save
      redirect_to couriers_path, notice: "Carrier #{@courier.name} added."
    else
      render :new, status: :unprocessable_entity
    end
  end

  def edit
  end

  def update
    if @courier.update(courier_params)
      redirect_to couriers_path, notice: "Carrier #{@courier.name} updated."
    else
      render :edit, status: :unprocessable_entity
    end
  end

  private

  def set_courier
    @courier = Courier.find(params[:id])
  end

  def courier_params
    params.expect(courier: %i[name active])
  end
end
