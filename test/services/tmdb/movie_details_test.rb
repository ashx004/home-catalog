require "test_helper"
require "json"

class TmdbMovieDetailsTest < ActiveSupport::TestCase
  test "parses the first genre from the details response" do
    body = {
      id: 603, title: "The Matrix", runtime: 136, release_date: "1999-03-31", poster_path: "/p.jpg",
      genres: [ { id: 28, name: "Action" }, { id: 878, name: "Science Fiction" } ],
      credits: { crew: [ { name: "Lana Wachowski", job: "Director" } ] }
    }.to_json
    service = Tmdb::MovieDetails.new(id: 603, api_key: "test-key")

    result = service.stub(:get, ok_response(body)) { service.call }

    assert_equal "Action", result.genre
    assert_equal "Action", result.attributes[:genre]
  end

  test "genre is nil when TMDB lists none" do
    body = { id: 1, title: "Untitled", genres: [] }.to_json
    service = Tmdb::MovieDetails.new(id: 1, api_key: "test-key")

    result = service.stub(:get, ok_response(body)) { service.call }

    assert_nil result.genre
  end

  private
    def ok_response(body)
      Net::HTTPOK.new("1.1", 200, "OK").tap do |response|
        response.define_singleton_method(:body) { body }
      end
    end
end
