require "test_helper"
require "json"

class OpenLibraryBookSearchTest < ActiveSupport::TestCase
  test "prefers a genre-like subject over places and the title" do
    body = { docs: [ {
      title: "The Lord of the Rings", author_name: [ "J. R. R. Tolkien" ],
      isbn: [ "9780261102354" ], number_of_pages_median: 300, first_publish_year: 1954,
      subject: [ "The Lord of the Rings", "Middle Earth (Imaginary place)", "Fantasy fiction" ]
    } ] }.to_json
    service = OpenLibrary::BookSearch.new(query: "lord of the rings")

    result = service.stub(:get, ok_response(body)) { service.call }.first

    assert_equal "Fantasy fiction", result.genre
  end

  test "falls back to the first subject when none looks like a genre" do
    body = { docs: [ {
      title: "Some Essays", author_name: [ "An Author" ], isbn: [ "9780000000001" ],
      subject: [ "Literary criticism" ]
    } ] }.to_json
    service = OpenLibrary::BookSearch.new(query: "essays")

    result = service.stub(:get, ok_response(body)) { service.call }.first

    assert_equal "Literary criticism", result.genre
  end

  private
    def ok_response(body)
      Net::HTTPOK.new("1.1", 200, "OK").tap do |response|
        response.define_singleton_method(:body) { body }
      end
    end
end
