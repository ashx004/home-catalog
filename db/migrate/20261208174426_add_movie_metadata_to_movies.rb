class AddMovieMetadataToMovies < ActiveRecord::Migration[8.1]
  def change
    add_column :movies, :release_year, :integer
    add_column :movies, :tmdb_id, :integer
    add_column :movies, :poster_path, :string
  end
end
