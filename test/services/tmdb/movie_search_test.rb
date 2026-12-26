require "test_helper"
require "json"

class TmdbMovieSearchTest < ActiveSupport::TestCase
  test "maps the first genre_id to a genre name" do
    body = { results: [ { id: 603, title: "The Matrix", genre_ids: [ 878, 28 ], poster_path: "/p.jpg" } ] }.to_json
    service = Tmdb::MovieSearch.new(query: "matrix", api_key: "test-key")

    result = service.stub(:get, ok_response(body)) { service.call }.first

    assert_equal "Science Fiction", result.genre
  end

  private
    def ok_response(body)
      Net::HTTPOK.new("1.1", 200, "OK").tap do |response|
        response.define_singleton_method(:body) { body }
      end
    end
end
