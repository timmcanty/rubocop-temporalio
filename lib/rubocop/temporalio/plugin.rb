# frozen_string_literal: true

require "lint_roller"
require "pathname"

module RuboCop
  module Temporalio
    class Plugin < LintRoller::Plugin
      def about
        LintRoller::About.new(
          name: "rubocop-temporalio",
          version: VERSION,
          homepage: "https://github.com/timmcanty/rubocop-temporalio",
          description: "RuboCop cops for Temporal.io Ruby SDK"
        )
      end

      def supported?(context)
        context.engine == :rubocop
      end

      def rules(_context)
        LintRoller::Rules.new(
          type: :path,
          config_format: :rubocop,
          value: Pathname.new(__dir__).join("../../../config/default.yml")
        )
      end
    end
  end
end
