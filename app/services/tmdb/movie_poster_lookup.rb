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

      match = Tmdb::MovieSearch.new(query: @title, release_year: @release_year, api_key: @api_key).call.find(&:poster_path)
      return unless match

      { tmdb_id: match.id, poster_path: match.poster_path }
    rescue SocketError, SystemCallError, IOError, EOFError, Timeout::Error, Net::OpenTimeout, Net::ReadTimeout => error
      Rails.logger.warn("TMDb poster lookup failed: #{error.message}")
      nil
    end
  end
end
