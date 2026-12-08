class Movie < ApplicationRecord
  def poster_url(size: "w342")
    return if poster_path.blank?

    "https://image.tmdb.org/t/p/#{size}#{poster_path}"
  end
end
