require "json"
require "net/http"
require "timeout"
require "uri"

module Tmdb
  class MovieDetails
    API_URL = "https://api.themoviedb.org/3/movie"
    Result = Struct.new(:id, :title, :director, :movie_length, :release_year, :poster_path, :genre, keyword_init: true) do
      def attributes
        { title: title, director: director, movie_length: movie_length, release_year: release_year, genre: genre }
      end

      def poster_url(size: "w500")
        "https://image.tmdb.org/t/p/#{size}#{poster_path}" if poster_path.present?
      end
    end

    def initialize(id:, api_key: ENV.fetch("TMDB_API_KEY", nil))
      @id = id.to_i
      @api_key = api_key
    end

    def call
      return if @id.zero? || @api_key.blank?

      response = get(request_uri)
      return unless response.is_a?(Net::HTTPSuccess)

      movie = JSON.parse(response.body)
      Result.new(
        id: movie["id"],
        title: movie["title"],
        director: directors(movie).presence || "Not listed",
        movie_length: movie["runtime"],
        release_year: movie["release_date"].to_s.first(4).presence,
        poster_path: movie["poster_path"],
        genre: Array(movie["genres"]).filter_map { |genre| genre["name"] }.first
      )
    rescue JSON::ParserError, SocketError, SystemCallError, IOError, EOFError, Timeout::Error, Net::OpenTimeout, Net::ReadTimeout => error
      Rails.logger.warn("TMDb movie details lookup failed: #{error.message}")
      nil
    end

    private

    def request_uri
      URI("#{API_URL}/#{@id}?#{URI.encode_www_form(api_key: @api_key, append_to_response: "credits")}")
    end

    def get(uri)
      Net::HTTP.start(uri.host, uri.port, use_ssl: true, open_timeout: 5, read_timeout: 8) do |http|
        http.request(Net::HTTP::Get.new(uri))
      end
    end

    def directors(movie)
      Array(movie.dig("credits", "crew")).filter_map do |person|
        person["name"] if person["job"] == "Director"
      end.join(", ")
    end
  end
end
