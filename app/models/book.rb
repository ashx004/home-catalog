class Book < ApplicationRecord
  validates :title, presence: true
  validates :author, presence: true

  def cover_url(size: "M")
    return if isbn.blank?

    clean_isbn = isbn.gsub(/[^0-9Xx]/, "")
    "https://covers.openlibrary.org/b/isbn/#{clean_isbn}-#{size}.jpg?default=false"
  end
end
