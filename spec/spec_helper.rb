# frozen_string_literal: true

require "rubocop"
require "rubocop-temporalio"
require "rubocop/rspec/expect_offense"
require "rubocop/rspec/support"

RSpec.configure do |config|
  config.include RuboCop::RSpec::ExpectOffense
end
