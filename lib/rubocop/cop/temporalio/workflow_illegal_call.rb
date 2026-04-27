# frozen_string_literal: true

module RuboCop
  module Cop
    module Temporalio
      # Checks for non-deterministic or illegal calls inside Temporal workflow
      # definitions. The Temporal SDK forbids these calls at runtime; this cop
      # catches them statically.
      #
      # The set of flagged calls is configurable via the `ForbiddenCalls` option.
      # Each entry maps a receiver constant name (e.g. "Thread") to either an
      # array of method names or "all".
      #
      # @example
      #   # bad
      #   class MyWorkflow < Temporalio::Workflow::Definition
      #     def execute
      #       Thread.new { do_work }
      #       Timeout.timeout(5) { call_service }
      #       Logger.new($stdout)
      #     end
      #   end
      #
      #   # good
      #   class MyWorkflow < Temporalio::Workflow::Definition
      #     def execute
      #       Temporalio::Workflow.logger.info("message")
      #     end
      #   end
      class WorkflowIllegalCall < RuboCop::Cop::Base
        MSG = "Avoid non-deterministic call `%<call>s` inside a Temporal workflow."

        def_node_matcher :workflow_superclass?, <<~PATTERN
          (const (const (const {nil? cbase} :Temporalio) :Workflow) :Definition)
        PATTERN

        def on_class(node)
          return unless workflow_superclass?(node.parent_class)

          node.body&.each_node(:send) do |send_node|
            next unless illegal_call?(send_node)

            add_offense(send_node, message: format(MSG, call: send_node.source))
          end
        end

        private

        def illegal_call?(node)
          return false unless node.receiver&.const_type?

          receiver_name = node.receiver.short_name.to_s
          method_name = node.method_name.to_s
          forbidden = cop_config["ForbiddenCalls"] || {}

          return false unless forbidden.key?(receiver_name)

          allowed_methods = forbidden[receiver_name]
          allowed_methods == "all" || allowed_methods.include?(method_name)
        end
      end
    end
  end
end
