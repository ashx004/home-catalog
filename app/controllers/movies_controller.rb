class MoviesController < ApplicationController
  before_action :set_movie, only: %i[ show edit destroy update ]

  SORTS = %w[genre title year newest].freeze

  def index
    @genres = Current.user.movies.available_genres
    @sort = SORTS.include?(params[:sort]) ? params[:sort] : "title"
    @movies = Current.user.movies
    @movies = @movies.with_genre(params[:genre]) if params[:genre].present?
    @movies = sorted_movies(@movies)
  end

  def show
  end

  def new
    @movie = Current.user.movies.build
    @search_results = search_results
  end

  def create
    @movie = Current.user.movies.build(movie_params)
    if @movie.save
      cache_poster(@movie)
      redirect_to @movie
    else
      render :new, status: :unprocessable_entity
    end
  end

  def import
    details = Tmdb::MovieDetails.new(id: params[:tmdb_id]).call
    unless details
      redirect_to new_movie_path, alert: "We could not load that movie. Please try again or add it manually."
      return
    end

    @movie = Current.user.movies.build(details.attributes)
    if @movie.save
      @movie.update_columns(tmdb_id: details.id, poster_path: details.poster_path)
      cache_remote_poster(@movie, details.poster_url)
      redirect_to @movie, notice: "Movie added to your catalog."
    else
      redirect_to new_movie_path, alert: @movie.errors.full_messages.to_sentence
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
      @movie.poster_image.purge if movie_details_changed? && @movie.poster_image.attached?
      cache_poster(@movie) if movie_details_changed? || @movie.poster_image.blank?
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
      params.expect(movie: [ :title, :director, :movie_length, :release_year, :genre ])
    end

    def movie_details_changed?
      @movie.saved_change_to_title? || @movie.saved_change_to_release_year?
    end

    def search_results
      return [] if params[:catalog_query].blank?

      Tmdb::MovieSearch.new(query: params[:catalog_query]).call
    end

    def sorted_movies(scope)
      case @sort
      when "genre" then scope.sorted_by_genre
      when "year" then scope.order(release_year: :desc, title: :asc)
      when "newest" then scope.order(created_at: :desc)
      else scope.sorted_by_title
      end
    end

    def cache_poster(movie)
      lookup_poster(movie)
      fill_genre(movie)
    end

    # Manual adds only carry a TMDB id via the poster lookup; fetch full
    # details to backfill genre, but never overwrite a manually entered one.
    def fill_genre(movie)
      return if movie.genre.present? || movie.tmdb_id.blank?

      genre = Tmdb::MovieDetails.new(id: movie.tmdb_id).call&.genre
      movie.update_columns(genre: genre) if genre.present?
    end

    def lookup_poster(movie)
      if movie_details_changed?
        updates = { tmdb_id: nil, poster_path: nil }
        updates[:genre] = nil unless movie.saved_change_to_genre?
        movie.update_columns(updates)
      end

      poster = Tmdb::MoviePosterLookup.new(
        title: movie.title,
        release_year: movie.release_year
      ).call
      return unless poster

      movie.update_columns(poster)
      cache_remote_poster(movie, movie.poster_url(size: "w500"))
    end

    def cache_remote_poster(movie, url)
      return if url.blank?

      Catalog::RemoteImageCache.new(
        record: movie,
        attachment: :poster_image,
        url: url,
        filename: "movie-poster-#{movie.id}"
      ).call
    end
end
