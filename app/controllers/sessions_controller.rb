class SessionsController < ApplicationController
  allow_unauthenticated_access only: %i[ new create ]
  rate_limit to: 10, within: 3.minutes, only: :create, with: -> { redirect_to new_session_path, alert: "しばらくしてから、もう一度お試しください。" }

  before_action :require_user, only: %i[ new create ]

  def new
  end

  def create
    if user = User.first&.authenticate(params[:password])
      start_new_session_for user
      redirect_to after_authentication_url
    else
      redirect_to new_session_path, alert: "パスワードが違います。"
    end
  end

  def destroy
    terminate_session
    redirect_to new_session_path, status: :see_other
  end

  private
    def require_user
      redirect_to first_run_path unless User.exists?
    end
end
