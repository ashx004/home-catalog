require "test_helper"

class BookTest < ActiveSupport::TestCase
  test "genre is stripped and blank becomes nil" do
    book = users(:one).books.create!(title: "X", author: "Y", isbn: "9780000000009", genre: "  Mystery ")
    blank = users(:one).books.create!(title: "Z", author: "Y", isbn: "9780000000010", genre: " ")

    assert_equal "Mystery", book.genre
    assert_nil blank.genre
  end

  test "with_genre matches case-insensitively" do
    assert_equal [ books(:two) ], users(:one).books.with_genre("MYSTERY").to_a
  end

  test "available_genres lists distinct genres" do
    assert_equal %w[Fantasy Mystery], users(:one).books.available_genres
  end
end
