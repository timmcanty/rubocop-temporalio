# frozen_string_literal: true

module RuboCop
  module Cop
    module Temporalio
      # Checks that Temporal workflow classes define an `execute` instance method.
      # The Temporal Ruby SDK raises `NotImplementedError` at runtime if `execute`
      # is missing. Common mistakes include naming it `run`, `call`, or `perform`.
      #
      # @example
      #   # bad
      #   class MyWorkflow < Temporalio::Workflow::Definition
      #     def run(name)
      #       # wrong method name
      #     end
      #   end
      #
      #   # good
      #   class MyWorkflow < Temporalio::Workflow::Definition
      #     def execute(name)
      #     end
      #   end
      class WorkflowMissingExecute < RuboCop::Cop::Base
        MSG = "Temporal workflow `%<name>s` must define an `execute` instance method."

        def_node_matcher :workflow_class?, <<~PATTERN
          (const (const (const {nil? cbase} :Temporalio) :Workflow) :Definition)
        PATTERN

        def on_class(node)
          return unless workflow_class?(node.parent_class)
          return if defines_execute?(node)

          class_name = node.identifier.short_name
          add_offense(node.identifier, message: format(MSG, name: class_name))
        end

        private

        def defines_execute?(class_node)
          class_node.body&.each_node(:def)&.any? { |n| n.method_name == :execute }
        end
      end
    end
  end
end
