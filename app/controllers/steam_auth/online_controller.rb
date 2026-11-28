# frozen_string_literal: true

module ::SteamAuth
  class OnlineController < ::ApplicationController
    requires_plugin PLUGIN_NAME

    before_action :ensure_logged_in

    def index
      raise Discourse::NotFound unless SiteSetting.steam_online_box_enabled
      render json: { users: SteamAuth::OnlineUsers.list }
    end
  end
end
