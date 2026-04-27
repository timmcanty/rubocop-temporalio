# frozen_string_literal: true

require "rubocop"
require_relative "temporalio/version"
require_relative "temporalio/plugin"

module RuboCop
  module Temporalio
  end
end

Dir[File.join(__dir__, "cop", "temporalio", "*.rb")].sort.each { |f| require f }
