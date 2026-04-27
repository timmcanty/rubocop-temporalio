# frozen_string_literal: true

module RuboCop
  module Cop
    module Temporalio
      # Checks for `sleep` or `Kernel.sleep` calls inside Temporal workflow definitions.
      # These bypass Temporal's timer system and are non-deterministic across replays.
      # Use `Temporalio::Workflow.sleep` instead.
      #
      # @example
      #   # bad
      #   class MyWorkflow < Temporalio::Workflow::Definition
      #     def execute
      #       sleep(10)
      #       Kernel.sleep(5)
      #     end
      #   end
      #
      #   # good
      #   class MyWorkflow < Temporalio::Workflow::Definition
      #     def execute
      #       Temporalio::Workflow.sleep(10)
      #     end
      #   end
      class WorkflowNoKernelSleep < RuboCop::Cop::Base
        extend AutoCorrector

        MSG = "Use `Temporalio::Workflow.sleep` instead of `%<original>s` inside a Temporal workflow."
        RESTRICT_ON_SEND = %i[sleep].freeze

        def_node_matcher :workflow_superclass?, <<~PATTERN
          (const (const (const {nil? cbase} :Temporalio) :Workflow) :Definition)
        PATTERN

        def on_class(node)
          return unless workflow_superclass?(node.parent_class)

          node.body&.each_node(:send) do |send_node|
            next unless send_node.method_name == :sleep
            next unless bare_sleep?(send_node) || kernel_sleep?(send_node)

            original = send_node.source
            add_offense(send_node, message: format(MSG, original: original)) do |corrector|
              args_source = send_node.arguments.map(&:source).join(", ")
              corrector.replace(send_node, "Temporalio::Workflow.sleep(#{args_source})")
            end
          end
        end

        private

        def bare_sleep?(node)
          node.receiver.nil?
        end

        def kernel_sleep?(node)
          node.receiver&.const_type? && node.receiver.short_name == :Kernel
        end
      end
    end
  end
end
