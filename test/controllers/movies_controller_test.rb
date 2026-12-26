require "test_helper"

class MoviesControllerTest < ActionDispatch::IntegrationTest
  setup do
    sign_in_as(users(:one))
  end

  test "index sorts by genre when requested" do
    get movies_path(sort: "genre")

    assert_response :success
    assert_operator response.body.index("Beta Movie"), :<, response.body.index("Alpha Movie")
  end

  test "index filters by genre case-insensitively" do
    get movies_path(genre: "drama")

    assert_response :success
    assert_includes response.body, "Alpha Movie"
    assert_not_includes response.body, "Beta Movie"
  end

  test "index ignores unknown sort values" do
    get movies_path(sort: "bogus; DROP TABLE movies")

    assert_response :success
    assert_includes response.body, "Alpha Movie"
  end

  test "import saves the genre from TMDB details" do
    details = Struct.new(:id, :genre, keyword_init: true) do
      def attributes
        { title: "The Matrix", director: "Lana Wachowski", movie_length: 136, release_year: 1999, genre: genre }
      end

      def poster_path
        nil
      end

      def poster_url
        nil
      end
    end.new(id: 603, genre: "Action")

    Tmdb::MovieDetails.stub(:new, ->(**_args) { fake_service(details) }) do
      post import_movies_path(tmdb_id: 603)
    end

    assert_redirected_to movie_path(Movie.last)
    assert_equal "Action", Movie.last.genre
  end

  test "manual create fills a blank genre from TMDB" do
    with_tmdb_stubs(genre: "Action") do
      post movies_path, params: { movie: { title: "The Matrix", director: "Lana Wachowski", movie_length: 136, release_year: 1999, genre: "" } }
    end

    assert_redirected_to movie_path(Movie.last)
    assert_equal "Action", Movie.last.genre
  end

  test "manual create keeps a manually entered genre" do
    with_tmdb_stubs(genre: "Action") do
      post movies_path, params: { movie: { title: "The Matrix", director: "Lana Wachowski", movie_length: 136, release_year: 1999, genre: "Western" } }
    end

    assert_equal "Western", Movie.last.genre
  end

  test "renaming a movie refreshes its genre from TMDB" do
    with_tmdb_stubs(genre: "Comedy") do
      patch movie_path(movies(:one)), params: { movie: { title: "Renamed", genre: movies(:one).genre } }
    end

    assert_equal "Comedy", movies(:one).reload.genre
  end

  private
    def fake_service(result)
      Object.new.tap do |service|
        service.define_singleton_method(:call) { result }
      end
    end

    def with_tmdb_stubs(genre:)
      details = Struct.new(:genre, keyword_init: true).new(genre: genre)
      poster = { tmdb_id: 603, poster_path: nil }
      Tmdb::MoviePosterLookup.stub(:new, ->(**_args) { fake_service(poster) }) do
        Tmdb::MovieDetails.stub(:new, ->(**_args) { fake_service(details) }) do
          yield
        end
      end
    end
end
