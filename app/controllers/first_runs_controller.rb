class FirstRunsController < ApplicationController
  allow_unauthenticated_access
  rate_limit to: 10, within: 3.minutes, only: :create, with: -> { redirect_to first_run_path, alert: "しばらくしてから、もう一度お試しください。" }

  before_action :prevent_repeats

  def show
    @user = User.new
  end

  def create
    @user = User.new(user_params)

    if @user.save
      start_new_session_for @user
      redirect_to root_path
    else
      render :show, status: :unprocessable_entity
    end
  end

  private
    def prevent_repeats
      redirect_to root_path if User.exists?
    end

    def user_params
      params.expect(user: %i[ password password_confirmation ])
    end
end
