class AddGenreToMovies < ActiveRecord::Migration[8.1]
  def change
    add_column :movies, :genre, :string
  end
end
