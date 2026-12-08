require "json"
require "net/http"
require "timeout"

module Tmdb
  class MoviePosterLookup
    API_URL = "https://api.themoviedb.org/3/search/movie"

    def initialize(title:, release_year:, api_key: ENV.fetch("TMDB_API_KEY", nil))
      @title = title
      @release_year = release_year
      @api_key = api_key
    end

    def call
      return if @title.blank? || @api_key.blank?

      uri = request_uri
      http = Net::HTTP.new(uri.host, uri.port)
      http.use_ssl = true
      http.open_timeout = 5
      http.read_timeout = 5
      response = http.start { |client| client.request(Net::HTTP::Get.new(uri)) }
      return unless response.is_a?(Net::HTTPSuccess)

      match = JSON.parse(response.body).fetch("results", []).find do |result|
        result["poster_path"].present?
      end
      return unless match

      { tmdb_id: match["id"], poster_path: match["poster_path"] }
    rescue JSON::ParserError, SocketError, Timeout::Error, Net::OpenTimeout, Net::ReadTimeout => error
      Rails.logger.warn("TMDb poster lookup failed: #{error.message}")
      nil
    end

    private

    def request_uri
      parameters = { api_key: @api_key, query: @title }
      parameters[:year] = @release_year if @release_year.present?
      URI("#{API_URL}?#{URI.encode_www_form(parameters)}")
    end
  end
end
