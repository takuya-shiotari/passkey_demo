# パスキー登録の前段として、まずメールアドレスとパスワードでアカウントを作る
class RegistrationsController < ApplicationController
  allow_unauthenticated_access
  rate_limit to: 10, within: 3.minutes, only: :create,
    with: -> { redirect_to new_registration_path, alert: "しばらくしてからお試しください。" }

  def new
    @user = User.new
  end

  def create
    @user = User.new(params.expect(user: %i[email_address password password_confirmation]))
    if @user.save
      start_new_session_for @user
      redirect_to passkeys_path, notice: "アカウントを作成しました。パスキーを登録しましょう。"
    else
      render :new, status: :unprocessable_content
    end
  end
end
