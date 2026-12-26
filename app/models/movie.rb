class Movie < ApplicationRecord
  belongs_to :user
  has_one_attached :poster_image

  validates :title, presence: true
  validates :director, presence: true
  validates :movie_length, presence: true
  validates :release_year, presence: true

  normalizes :genre, with: ->(value) { value.to_s.strip.presence }

  scope :with_genre, ->(genre) { where("LOWER(genre) = LOWER(?)", genre) }
  scope :sorted_by_genre, -> { order(:genre, :title) }
  scope :sorted_by_title, -> { order(:title) }

  def self.available_genres
    where.not(genre: nil).where.not(genre: "").distinct.order(:genre).pluck(:genre)
  end

  def poster_url(size: "w342")
    return if poster_path.blank?

    "https://image.tmdb.org/t/p/#{size}#{poster_path}"
  end
end
