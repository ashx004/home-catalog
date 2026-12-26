namespace :genres do
  desc "Backfill blank movie/book genres from TMDB / Open Library"
  task backfill: :environment do
    Movie.where(genre: nil).or(Movie.where(genre: "")).find_each do |movie|
      genre = genre_for_movie(movie)
      if genre.present?
        movie.update_columns(genre: genre)
        puts "Movie #{movie.id}: #{genre}"
      else
        puts "Movie #{movie.id}: no genre found"
      end
    rescue StandardError => error
      puts "Movie #{movie.id}: failed (#{error.message})"
    end

    Book.where(genre: nil).or(Book.where(genre: "")).find_each do |book|
      genre = OpenLibrary::BookDetails.new(isbn: book.isbn).call&.genre
      if genre.present?
        book.update_columns(genre: genre)
        puts "Book #{book.id}: #{genre}"
      else
        puts "Book #{book.id}: no genre found"
      end
    rescue StandardError => error
      puts "Book #{book.id}: failed (#{error.message})"
    end
  end

  # TMDB details are keyed by tmdb_id; records added manually may only have
  # one if the poster lookup matched, so fall back to a title/year lookup.
  def genre_for_movie(movie)
    tmdb_id = movie.tmdb_id
    if tmdb_id.blank?
      poster = Tmdb::MoviePosterLookup.new(title: movie.title, release_year: movie.release_year).call
      tmdb_id = poster&.dig(:tmdb_id)
      movie.update_columns(tmdb_id: tmdb_id, poster_path: poster[:poster_path]) if poster
    end
    Tmdb::MovieDetails.new(id: tmdb_id).call&.genre if tmdb_id.present?
  end
end
