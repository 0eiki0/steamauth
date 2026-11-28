# frozen_string_literal: true

# name: discourse-steam-login
# about: Anmeldung und Registrierung mit einem Steam-Konto
# version: 1.1.0
# authors: Marcel Eikmeier
# url: https://github.com/0eiki0/steamauth
# required_version: 3.3.0

enabled_site_setting :steam_login_enabled

register_asset "stylesheets/steam-online.scss"

module ::SteamAuth
  PLUGIN_NAME = "discourse-steam-login"
end

require_relative "lib/steam_auth/strategy"
require_relative "lib/steam_auth/authenticator"

register_svg_icon "fab-steam"

auth_provider authenticator: SteamAuth::Authenticator.new, icon: "fab-steam"

after_initialize do
  module ::SteamAuth
    class Engine < ::Rails::Engine
      engine_name PLUGIN_NAME
      isolate_namespace SteamAuth
    end
  end

  require_relative "lib/steam_auth/online_users"
  require_relative "app/controllers/steam_auth/online_controller"

  SteamAuth::Engine.routes.draw { get "/online" => "online#index" }
  Discourse::Application.routes.append { mount ::SteamAuth::Engine, at: "/steam-auth" }
end
