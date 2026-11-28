# frozen_string_literal: true

require "net/http"
require "uri"
require "json"

module ::SteamAuth
  # Liefert die Forum-Nutzer mit verknüpftem Steam-Konto, die gerade auf Steam online sind.
  # Das Ergebnis wird kurz zwischengespeichert, damit die Steam Web API nicht bei jedem
  # Seitenaufruf gefragt wird.
  module OnlineUsers
    CACHE_KEY = "steam_auth_online_users"
    CACHE_TTL = 2.minutes
    PLAYER_SUMMARIES_URL = "https://api.steampowered.com/ISteamUser/GetPlayerSummaries/v2/"
    BATCH_SIZE = 100 # Maximum der Steam Web API pro Anfrage
    HTTP_TIMEOUT = 10 # Sekunden

    # personastate der Steam Web API
    STATES = { 1 => "online", 2 => "busy", 3 => "away", 4 => "snooze", 5 => "online", 6 => "online" }.freeze
    STATE_ORDER = { "online" => 0, "busy" => 1, "away" => 2, "snooze" => 3 }.freeze

    def self.list
      cached = Discourse.cache.read(CACHE_KEY)
      return cached unless cached.nil?

      DistributedMutex.synchronize(CACHE_KEY, validity: 60) do
        Discourse.cache.read(CACHE_KEY) ||
          compute.tap { |result| Discourse.cache.write(CACHE_KEY, result, expires_in: CACHE_TTL) }
      end
    end

    def self.clear_cache
      Discourse.cache.delete(CACHE_KEY)
    end

    def self.compute
      key = SiteSetting.steam_web_api_key.to_s.strip
      return [] if key.empty?

      steam_ids_by_user =
        UserAssociatedAccount
          .where(provider_name: "steam")
          .where.not(user_id: nil)
          .pluck(:user_id, :provider_uid)
          .to_h
      return [] if steam_ids_by_user.empty?

      users =
        User
          .real
          .activated
          .not_suspended
          .where(staged: false, id: steam_ids_by_user.keys)
          .includes(:user_option)
          .reject { |user| hides_presence?(user) }
      return [] if users.empty?

      players = fetch_players(key, users.map { |user| steam_ids_by_user[user.id] })

      users
        .filter_map do |user|
          steam_id = steam_ids_by_user[user.id]
          player = players[steam_id]
          state = STATES[player&.dig("personastate").to_i]
          next if state.nil?

          {
            id: user.id,
            username: user.username,
            name: user.name,
            avatar_template: user.avatar_template,
            steam_name: player["personaname"].presence,
            state: state,
            game: player["gameextrainfo"].presence,
            profile_url: profile_url(player, steam_id),
          }
        end
        .sort_by { |u| [u[:game] ? 0 : 1, STATE_ORDER[u[:state]], u[:username].downcase] }
    end

    # Nur echte Steam-Community-Links verwenden, sonst den Link über die SteamID64 bauen
    def self.profile_url(player, steam_id)
      url = player["profileurl"].to_s
      return url if url.match?(%r{\Ahttps://steamcommunity\.com/(id|profiles)/[^/?#\s]+/?\z})
      "https://steamcommunity.com/profiles/#{steam_id}"
    end

    # Wer in Discourse "Profil und Anwesenheit verbergen" gewählt hat, wird nicht angezeigt
    def self.hides_presence?(user)
      option = user.user_option
      return false if option.nil?
      %i[hide_presence hide_profile_and_presence].any? do |attr|
        option.respond_to?(attr) && option.public_send(attr)
      end
    end

    def self.fetch_players(key, steam_ids)
      steam_ids
        .compact
        .uniq
        .each_slice(BATCH_SIZE)
        .each_with_object({}) do |batch, result|
          fetch_batch(key, batch).each { |player| result[player["steamid"]] = player }
        end
    end

    def self.fetch_batch(key, steam_ids)
      uri = URI(PLAYER_SUMMARIES_URL)
      uri.query = URI.encode_www_form(key: key, steamids: steam_ids.join(","))
      response =
        Net::HTTP.start(
          uri.host,
          uri.port,
          use_ssl: true,
          open_timeout: HTTP_TIMEOUT,
          read_timeout: HTTP_TIMEOUT,
        ) { |http| http.request(Net::HTTP::Get.new(uri)) }
      return [] unless response.is_a?(Net::HTTPSuccess)

      JSON.parse(response.body).dig("response", "players") || []
    rescue StandardError => e
      Rails.logger.warn("[#{PLUGIN_NAME}] Steam-Onlinestatus konnte nicht geladen werden: #{e.class}")
      []
    end
  end
end
