require "test_helper"

class MovieTest < ActiveSupport::TestCase
  test "genre is stripped and blank becomes nil" do
    movie = users(:one).movies.create!(title: "X", director: "Y", movie_length: 1, release_year: 2000, genre: "  Action ")
    blank = users(:one).movies.create!(title: "Z", director: "Y", movie_length: 1, release_year: 2000, genre: " ")

    assert_equal "Action", movie.genre
    assert_nil blank.genre
  end

  test "with_genre matches case-insensitively" do
    assert_equal [ movies(:one) ], users(:one).movies.with_genre("drama").to_a
  end

  test "available_genres lists distinct genres" do
    assert_equal %w[Comedy Drama], users(:one).movies.available_genres
  end

  test "sorted_by_genre orders by genre then title with blanks last" do
    users(:one).movies.create!(title: "Aardvark", director: "Y", movie_length: 1, release_year: 2000)

    titles = users(:one).movies.sorted_by_genre.map(&:title)

    assert_equal "Aardvark", titles.last
    assert_equal "Beta Movie", titles.first
  end
end
