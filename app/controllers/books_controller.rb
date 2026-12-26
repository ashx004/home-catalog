class BooksController < ApplicationController
  before_action :set_book, only: %i[ show edit update destroy ]

  SORTS = %w[genre title author newest].freeze

  def index
    @genres = Current.user.books.available_genres
    @sort = SORTS.include?(params[:sort]) ? params[:sort] : "title"
    @books = Current.user.books
    @books = @books.with_genre(params[:genre]) if params[:genre].present?
    @books = sorted_books(@books)
  end

  def show
  end

  def new
    @book = Current.user.books.build
    @search_results = search_results
  end

  def create
    @book = Current.user.books.build(book_params)
    if @book.save
      cache_cover(@book, @book.isbn)
      redirect_to @book
    else
      render :new, status: :unprocessable_entity
    end
  end

  def import
    @book = Current.user.books.build(import_attributes)
    if @book.save
      fill_genre(@book) if @book.genre.blank?
      cache_remote_cover(@book, params[:cover_url])
      redirect_to @book, notice: "Book added to your catalog."
    else
      redirect_to new_book_path, alert: @book.errors.full_messages.to_sentence
    end
  end

  def edit
  end

  def update
    if @book.update(book_params)
      @book.cover_image.purge if @book.saved_change_to_isbn? && @book.cover_image.attached?
      if @book.saved_change_to_isbn? || @book.cover_image.blank?
        cache_cover(@book, @book.isbn, refresh_genre: @book.saved_change_to_isbn?)
      end
      redirect_to @book
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    @book.destroy
    redirect_to books_path
  end

  private
    def set_book
      @book = Current.user.books.find(params[:id])
    end

    def book_params
      params.expect(book: [ :title, :author, :page_count, :isbn, :genre ])
    end

    def import_attributes
      {
        title: params[:title],
        author: params[:author],
        page_count: params[:page_count],
        isbn: params[:isbn].to_s.delete("^0-9Xx"),
        genre: params[:genre].to_s.strip.presence
      }
    end

    def search_results
      return [] if params[:catalog_query].blank?

      OpenLibrary::BookSearch.new(query: params[:catalog_query]).call
    end

    def sorted_books(scope)
      case @sort
      when "genre" then scope.sorted_by_genre
      when "author" then scope.order(:author, :title)
      when "newest" then scope.order(created_at: :desc)
      else scope.sorted_by_title
      end
    end

    def cache_cover(book, isbn, refresh_genre: false)
      details = OpenLibrary::BookDetails.new(isbn: isbn).call
      return unless details

      assign_genre(book, details.genre, refresh: refresh_genre)
      cache_remote_cover(book, details.cover_url) if details.cover_url.present?
    end

    # Import passes genre from search results; only look it up by ISBN when
    # the search returned none.
    def fill_genre(book)
      genre = OpenLibrary::BookDetails.new(isbn: book.isbn).call&.genre
      assign_genre(book, genre)
    end

    def assign_genre(book, genre, refresh: false)
      return if genre.blank?
      return if book.genre.present? && !(refresh && !book.saved_change_to_genre?)

      book.update_columns(genre: genre)
    end

    def cache_remote_cover(book, url)
      Catalog::RemoteImageCache.new(
        record: book,
        attachment: :cover_image,
        url: url,
        filename: "book-cover-#{book.id}"
      ).call
    end
end
