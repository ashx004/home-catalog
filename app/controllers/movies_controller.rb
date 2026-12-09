class MoviesController < ApplicationController
  before_action :set_movie, only: %i[ show edit destroy update ]

  def index
    @movies = Current.user.movies
  end

  def show
  end

  def new
    @movie = Current.user.movies.build
  end

  def create
    @movie = Current.user.movies.build(movie_params)
    if @movie.save
      lookup_poster(@movie)
      redirect_to @movie
    else
      render :new, status: :unprocessable_entity
    end
  end

  def edit
  end

  def destroy
    @movie.destroy
    redirect_to movies_path
  end

  def update
    if @movie.update(movie_params)
      lookup_poster(@movie) if movie_details_changed? || @movie.poster_path.blank?
      redirect_to @movie
    else
      render :edit, status: :unprocessable_entity
    end
  end

  private
    def set_movie
      @movie = Current.user.movies.find(params[:id])
    end

    def movie_params
      params.expect(movie: [ :title, :director, :movie_length, :release_year ])
    end

    def movie_details_changed?
      @movie.saved_change_to_title? || @movie.saved_change_to_release_year?
    end

    def lookup_poster(movie)
      movie.update_columns(tmdb_id: nil, poster_path: nil) if movie_details_changed?

      poster = Tmdb::MoviePosterLookup.new(
        title: movie.title,
        release_year: movie.release_year
      ).call
      movie.update_columns(poster) if poster
    end
end
