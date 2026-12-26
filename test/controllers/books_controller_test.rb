require "test_helper"

class BooksControllerTest < ActionDispatch::IntegrationTest
  setup do
    sign_in_as(users(:one))
  end

  test "index sorts by genre when requested" do
    users(:one).books.create!(title: "Gamma Book", author: "A", isbn: "9780000000003", genre: "Biography")

    get books_path(sort: "genre")

    assert_response :success
    assert_operator response.body.index("Gamma Book"), :<, response.body.index("Alpha Book")
    assert_operator response.body.index("Alpha Book"), :<, response.body.index("Beta Book")
  end

  test "index filters by genre case-insensitively" do
    get books_path(genre: "mystery")

    assert_response :success
    assert_includes response.body, "Beta Book"
    assert_not_includes response.body, "Alpha Book"
  end

  test "import saves the genre passed from search results" do
    post import_books_path(title: "New Book", author: "An Author", isbn: "9780000000004", page_count: 123, genre: "Horror")

    assert_redirected_to book_path(Book.last)
    assert_equal "Horror", Book.last.genre
  end

  test "import fills a missing genre from Open Library by ISBN" do
    with_book_details_stub(genre: "Mystery") do
      post import_books_path(title: "New Book", author: "An Author", isbn: "9780000000004", page_count: 123)
    end

    assert_equal "Mystery", Book.last.genre
  end

  test "manual create fills a blank genre from Open Library" do
    with_book_details_stub(genre: "Fantasy") do
      post books_path, params: { book: { title: "New Book", author: "An Author", isbn: "9780000000005", genre: "" } }
    end

    assert_redirected_to book_path(Book.last)
    assert_equal "Fantasy", Book.last.genre
  end

  test "manual create keeps a manually entered genre" do
    with_book_details_stub(genre: "Fantasy") do
      post books_path, params: { book: { title: "New Book", author: "An Author", isbn: "9780000000005", genre: "Poetry" } }
    end

    assert_equal "Poetry", Book.last.genre
  end

  test "changing ISBN refreshes the genre" do
    with_book_details_stub(genre: "History") do
      patch book_path(books(:one)), params: { book: { isbn: "9780000000006" } }
    end

    assert_equal "History", books(:one).reload.genre
  end

  private
    def with_book_details_stub(genre:)
      result = Struct.new(:genre, :cover_url, keyword_init: true).new(genre: genre, cover_url: nil)
      fake = Object.new
      fake.define_singleton_method(:call) { result }
      OpenLibrary::BookDetails.stub(:new, ->(**_args) { fake }) { yield }
    end
end
