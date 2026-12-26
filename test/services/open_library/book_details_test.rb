require "test_helper"
require "json"

class OpenLibraryBookDetailsTest < ActiveSupport::TestCase
  test "parses the first subject as genre" do
    body = {
      "ISBN:9780385472579" => {
        title: "Zen speaks", number_of_pages: 159,
        authors: [ { name: "Zhizhong Cai" } ],
        subjects: [ { name: "Caricatures and cartoons" }, { name: "Zen Buddhism" } ],
        cover: { large: "https://example.com/cover.jpg" }
      }
    }.to_json
    service = OpenLibrary::BookDetails.new(isbn: "978-0-385-47257-9")

    result = service.stub(:get, ok_response(body)) { service.call }

    assert_equal "Caricatures and cartoons", result.genre
    assert_equal "Caricatures and cartoons", result.attributes[:genre]
  end

  private
    def ok_response(body)
      Net::HTTPOK.new("1.1", 200, "OK").tap do |response|
        response.define_singleton_method(:body) { body }
      end
    end
end
