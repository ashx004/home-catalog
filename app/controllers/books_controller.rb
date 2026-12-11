class BooksController < ApplicationController
  before_action :set_book, only: %i[ show edit update destroy ]

  def index
    @books = Current.user.books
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
      cache_cover(@book, @book.isbn) if @book.saved_change_to_isbn? || @book.cover_image.blank?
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
      params.expect(book: [ :title, :author, :page_count, :isbn ])
    end

    def import_attributes
      {
        title: params[:title],
        author: params[:author],
        page_count: params[:page_count],
        isbn: params[:isbn].to_s.delete("^0-9Xx")
      }
    end

    def search_results
      return [] if params[:catalog_query].blank?

      OpenLibrary::BookSearch.new(query: params[:catalog_query]).call
    end

    def cache_cover(book, isbn)
      details = OpenLibrary::BookDetails.new(isbn: isbn).call
      return unless details&.cover_url

      cache_remote_cover(book, details.cover_url)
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
