class Book < ApplicationRecord
  belongs_to :user
  has_one_attached :cover_image

  validates :title, presence: true
  validates :author, presence: true
  validates :isbn, presence: true

  normalizes :genre, with: ->(value) { value.to_s.strip.presence }

  scope :with_genre, ->(genre) { where("LOWER(genre) = LOWER(?)", genre) }
  scope :sorted_by_genre, -> { order(:genre, :title) }
  scope :sorted_by_title, -> { order(:title) }

  def self.available_genres
    where.not(genre: nil).where.not(genre: "").distinct.order(:genre).pluck(:genre)
  end

  def cover_url(size: "M")
    return if isbn.blank?

    clean_isbn = isbn.gsub(/[^0-9Xx]/, "")
    "https://covers.openlibrary.org/b/isbn/#{clean_isbn}-#{size}.jpg?default=false"
  end
end
