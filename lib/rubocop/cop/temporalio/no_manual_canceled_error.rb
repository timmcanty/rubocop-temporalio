# frozen_string_literal: true

module RuboCop
  module Cop
    module Temporalio
      # Checks for manual `raise Temporalio::Error::CanceledError` calls.
      # `CanceledError` is a platform lifecycle event raised by the Temporal framework
      # itself; user code should never raise it manually.
      #
      # @example
      #   # bad
      #   raise Temporalio::Error::CanceledError
      #
      #   # good — handle cancellation via the cancellation token
      #   Temporalio::Workflow.cancellation.check!
      class NoManualCanceledError < RuboCop::Cop::Base
        MSG = "Do not raise `Temporalio::Error::CanceledError` manually; " \
              "it is a platform lifecycle event raised by the Temporal framework."

        RESTRICT_ON_SEND = %i[raise].freeze

        def_node_matcher :canceled_error?, <<~PATTERN
          (const (const (const {nil? cbase} :Temporalio) :Error) :CanceledError)
        PATTERN

        def on_send(node)
          return unless node.method_name == :raise
          return if node.arguments.empty?

          add_offense(node) if canceled_error?(node.first_argument)
        end
      end
    end
  end
end
