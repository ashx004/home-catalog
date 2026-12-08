class Book < ApplicationRecord
  validates :title, presence: true
  validates :author, presence: true

  def cover_url
    return if isbn.blank?

    clean_isbn = isbn.gsub(/[0-9Xx]/, "")
    "https://cover.openlibrary.org/b/isbn/#{clean_isbn}-M.jpg?default=false"
  end
end
