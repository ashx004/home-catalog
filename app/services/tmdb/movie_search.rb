require "json"
require "net/http"
require "timeout"
require "uri"

module Tmdb
  class MovieSearch
    API_URL = "https://api.themoviedb.org/3/search/movie"
    # Names for the genre_ids returned by search (GET /3/genre/movie/list).
    GENRES = {
      28 => "Action", 12 => "Adventure", 16 => "Animation", 35 => "Comedy",
      80 => "Crime", 99 => "Documentary", 18 => "Drama", 10751 => "Family",
      14 => "Fantasy", 36 => "History", 27 => "Horror", 10402 => "Music",
      9648 => "Mystery", 10749 => "Romance", 878 => "Science Fiction",
      10770 => "TV Movie", 53 => "Thriller", 10752 => "War", 37 => "Western"
    }.freeze
    Result = Struct.new(:id, :title, :release_year, :overview, :poster_path, :genre, keyword_init: true) do
      def poster_url(size: "w185")
        "https://image.tmdb.org/t/p/#{size}#{poster_path}" if poster_path.present?
      end
    end

    def initialize(query:, release_year: nil, api_key: ENV.fetch("TMDB_API_KEY", nil))
      @query = query.to_s.strip
      @release_year = release_year
      @api_key = api_key
    end

    def call
      return [] if @query.blank? || @api_key.blank?

      response = get(request_uri)
      return [] unless response.is_a?(Net::HTTPSuccess)

      JSON.parse(response.body).fetch("results", []).first(8).map do |movie|
        Result.new(
          id: movie["id"],
          title: movie["title"],
          release_year: movie["release_date"].to_s.first(4).presence,
          overview: movie["overview"],
          poster_path: movie["poster_path"],
          genre: GENRES[Array(movie["genre_ids"]).first]
        )
      end
    rescue JSON::ParserError, SocketError, SystemCallError, IOError, EOFError, Timeout::Error, Net::OpenTimeout, Net::ReadTimeout => error
      Rails.logger.warn("TMDb movie search failed: #{error.message}")
      []
    end

    private

    def request_uri
      parameters = { api_key: @api_key, query: @query }
      parameters[:year] = @release_year if @release_year.present?
      URI("#{API_URL}?#{URI.encode_www_form(parameters)}")
    end

    def get(uri)
      Net::HTTP.start(uri.host, uri.port, use_ssl: true, open_timeout: 5, read_timeout: 8) do |http|
        http.request(Net::HTTP::Get.new(uri))
      end
    end
  end
end
