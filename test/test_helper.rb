ENV["RAILS_ENV"] ||= "test"
require_relative "../config/environment"
require "rails/test_help"
require_relative "test_helpers/session_test_helper"

# Minimal replacement for minitest/mock's Object#stub (removed in Minitest 6):
# temporarily overrides a singleton method for the duration of the block.
class Object
  def stub(name, replacement)
    repl = replacement
    singleton_class.define_method(name) do |*args, **kwargs, &blk|
      repl.respond_to?(:call) ? repl.call(*args, **kwargs, &blk) : repl
    end
    yield
  ensure
    singleton_class.remove_method(name) rescue nil
  end
end

module ActiveSupport
  class TestCase
    # Run tests in parallel with specified workers
    parallelize(workers: :number_of_processors, with: :threads)

    # Setup all fixtures in test/fixtures/*.yml for all tests in alphabetical order.
    fixtures :all

    # Add more helper methods to be used by all tests here...
  end
end
