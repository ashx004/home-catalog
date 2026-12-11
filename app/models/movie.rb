class Movie < ApplicationRecord
  belongs_to :user
  has_one_attached :poster_image

  validates :title, presence: true
  validates :director, presence: true
  validates :movie_length, presence: true
  validates :release_year, presence: true

  def poster_url(size: "w342")
    return if poster_path.blank?

    "https://image.tmdb.org/t/p/#{size}#{poster_path}"
  end
end
