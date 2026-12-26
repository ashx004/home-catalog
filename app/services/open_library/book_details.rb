require "json"
require "net/http"
require "timeout"
require "uri"

module OpenLibrary
  class BookDetails
    Result = Struct.new(:title, :author, :page_count, :isbn, :cover_url, :genre, keyword_init: true) do
      def attributes
        { title: title, author: author, page_count: page_count, isbn: isbn, genre: genre }
      end
    end

    def initialize(isbn:)
      @isbn = isbn.to_s.delete("^0-9Xx")
    end

    def call
      return if @isbn.blank?

      response = get(request_uri)
      return unless response.is_a?(Net::HTTPSuccess)

      data = JSON.parse(response.body).fetch("ISBN:#{@isbn}", nil)
      return unless data

      Result.new(
        title: data["title"],
        author: Array(data["authors"]).filter_map { |author| author["name"] }.join(", ").presence || "Unknown author",
        page_count: data["number_of_pages"],
        isbn: @isbn,
        cover_url: data.dig("cover", "large") || data.dig("cover", "medium"),
        genre: preferred_genre(data)
      )
    rescue JSON::ParserError, SocketError, SystemCallError, IOError, EOFError, Timeout::Error, Net::OpenTimeout, Net::ReadTimeout => error
      Rails.logger.warn("Open Library details lookup failed: #{error.message}")
      nil
    end

    private

    SPECIFIC_GENRE_PATTERN = /science fiction|fantasy|mystery|horror|romance|adventure|thriller|detective/i
    GENERIC_GENRE_PATTERN = /fiction/i

    # Books API subjects are [{ "name" => ..., "url" => ... }] (edition-level),
    # but are still free-form tags: prefer a specific genre, then any fiction
    # tag, otherwise the first subject that isn't the title itself.
    def preferred_genre(data)
      subjects = Array(data["subjects"]).filter_map { |subject| subject["name"] }
      subjects = subjects.reject { |subject| subject.casecmp?(data["title"].to_s) }
      subjects.find { |subject| subject.match?(SPECIFIC_GENRE_PATTERN) } ||
        subjects.find { |subject| subject.match?(GENERIC_GENRE_PATTERN) } ||
        subjects.first
    end

    def request_uri
      URI("https://openlibrary.org/api/books?#{URI.encode_www_form(bibkeys: "ISBN:#{@isbn}", format: "json", jscmd: "data")}")
    end

    def get(uri)
      Net::HTTP.start(uri.host, uri.port, use_ssl: true, open_timeout: 5, read_timeout: 8) do |http|
        http.request(Net::HTTP::Get.new(uri))
      end
    end
  end
end
