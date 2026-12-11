require "net/http"
require "stringio"
require "timeout"
require "uri"

module Catalog
  # Downloads provider artwork once and stores it with the record so catalog pages
  # do not depend on a third-party image host after an item has been added.
  class RemoteImageCache
    MAX_IMAGE_SIZE = 10.megabytes
    ALLOWED_HOSTS = %w[covers.openlibrary.org image.tmdb.org].freeze

    def initialize(record:, attachment:, url:, filename:)
      @record = record
      @attachment = attachment
      @url = url
      @filename = filename
    end

    def call
      return false if @url.blank?

      uri = URI.parse(@url)
      return false unless uri.is_a?(URI::HTTPS) && ALLOWED_HOSTS.include?(uri.host)

      response = request(uri)
      return false unless response.is_a?(Net::HTTPSuccess)

      content_type = response.content_type.to_s.downcase
      return false unless content_type.start_with?("image/")
      return false if response.content_length && response.content_length > MAX_IMAGE_SIZE
      return false if response.body.bytesize > MAX_IMAGE_SIZE

      @record.public_send(@attachment).attach(
        io: StringIO.new(response.body),
        filename: "#{@filename}.#{extension_for(content_type)}",
        content_type: content_type
      )
      true
    rescue URI::InvalidURIError, SocketError, SystemCallError, IOError, EOFError, Timeout::Error, Net::OpenTimeout, Net::ReadTimeout => error
      Rails.logger.warn("Could not cache catalog artwork: #{error.message}")
      false
    end

    private

    def request(uri)
      Net::HTTP.start(uri.host, uri.port, use_ssl: true, open_timeout: 5, read_timeout: 10) do |http|
        http.request(Net::HTTP::Get.new(uri))
      end
    end

    def extension_for(content_type)
      { "image/jpeg" => "jpg", "image/png" => "png", "image/webp" => "webp" }.fetch(content_type, "img")
    end
  end
end
