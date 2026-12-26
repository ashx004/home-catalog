require "json"
require "net/http"
require "timeout"
require "uri"

module OpenLibrary
  class BookSearch
    API_URL = "https://openlibrary.org/search.json"
    Result = Struct.new(:title, :author, :page_count, :isbn, :cover_url, :published_year, :genre, keyword_init: true)
    SPECIFIC_GENRE_PATTERN = /science fiction|fantasy|mystery|horror|romance|adventure|thriller|detective/i
    GENERIC_GENRE_PATTERN = /fiction/i

    def initialize(query:)
      @query = query.to_s.strip
    end

    def call
      return [] if @query.blank?

      documents.filter_map do |document|
        isbn = preferred_isbn(document["isbn"])
        next if isbn.blank?

        Result.new(
          title: document["title"],
          author: Array(document["author_name"]).join(", ").presence || "Unknown author",
          page_count: document["number_of_pages_median"],
          isbn: isbn,
          cover_url: cover_url(document["cover_i"]),
          published_year: document["first_publish_year"],
          genre: preferred_genre(document)
        )
      end
    rescue JSON::ParserError, SocketError, SystemCallError, IOError, EOFError, Timeout::Error, Net::OpenTimeout, Net::ReadTimeout => error
      Rails.logger.warn("Open Library search failed: #{error.message}")
      []
    end

    private

    def documents
      parameters = {
        q: "#{@query} language:eng",
        lang: "en",
        limit: 8,
        fields: "title,author_name,number_of_pages_median,isbn,cover_i,first_publish_year,subject"
      }
      uri = URI("#{API_URL}?#{URI.encode_www_form(parameters)}")
      response = get(uri)
      return [] unless response.is_a?(Net::HTTPSuccess)

      JSON.parse(response.body).fetch("docs", [])
    end

    def get(uri)
      Net::HTTP.start(uri.host, uri.port, use_ssl: true, open_timeout: 5, read_timeout: 8) do |http|
        http.request(Net::HTTP::Get.new(uri))
      end
    end

    def preferred_isbn(isbns)
      Array(isbns).find { |isbn| isbn.delete("^0-9Xx").length == 13 } || Array(isbns).first
    end

    def cover_url(cover_id)
      "https://covers.openlibrary.org/b/id/#{cover_id}-M.jpg" if cover_id.present?
    end

    # Subjects are free-form work tags (often the title itself or a place);
    # prefer one that looks like a genre, otherwise fall back to the first.
    def preferred_genre(document)
      subjects = Array(document["subject"]).reject { |subject| subject.casecmp?(document["title"].to_s) }
      subjects.find { |subject| subject.match?(SPECIFIC_GENRE_PATTERN) } ||
        subjects.find { |subject| subject.match?(GENERIC_GENRE_PATTERN) } ||
        subjects.first
    end
  end
end
