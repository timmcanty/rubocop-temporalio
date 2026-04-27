# frozen_string_literal: true

module RuboCop
  module Cop
    module Temporalio
      # Checks that Temporal workflow `execute` methods wait for all signal and
      # update handlers to finish before returning, using
      # `Temporalio::Workflow.all_handlers_finished?`. Without this guard, in-flight
      # handlers may be abandoned when the workflow completes.
      #
      # This cop only flags when the workflow class defines at least one signal
      # or update handler (via `workflow_signal` or `workflow_update` decorators).
      #
      # @example
      #   # bad
      #   class MyWorkflow < Temporalio::Workflow::Definition
      #     workflow_signal
      #     def my_signal; end
      #
      #     def execute
      #       # no all_handlers_finished? guard
      #       do_work
      #     end
      #   end
      #
      #   # good
      #   class MyWorkflow < Temporalio::Workflow::Definition
      #     workflow_signal
      #     def my_signal; end
      #
      #     def execute
      #       do_work
      #       Temporalio::Workflow.wait_condition { Temporalio::Workflow.all_handlers_finished? }
      #     end
      #   end
      class WaitForHandlersBeforeReturn < RuboCop::Cop::Base
        MSG = "Workflow `execute` should call `Temporalio::Workflow.all_handlers_finished?` " \
              "before returning when signal or update handlers are defined."

        def_node_matcher :workflow_superclass?, <<~PATTERN
          (const (const (const {nil? cbase} :Temporalio) :Workflow) :Definition)
        PATTERN

        def_node_matcher :handler_decorator?, <<~PATTERN
          (send {nil? self} {:workflow_signal :workflow_update} ...)
        PATTERN

        def on_class(node)
          return unless workflow_superclass?(node.parent_class)
          return unless has_handler_decorators?(node)

          execute_method = find_execute_method(node)
          return unless execute_method
          return if calls_all_handlers_finished?(execute_method)

          add_offense(execute_method)
        end

        private

        def has_handler_decorators?(class_node)
          return false unless class_node.body

          class_node.body.each_node(:send).any? { |n| handler_decorator?(n) }
        end

        def find_execute_method(class_node)
          class_node.body&.each_node(:def)&.find { |n| n.method_name == :execute }
        end

        def calls_all_handlers_finished?(def_node)
          def_node.each_node(:send).any? { |n| n.method_name == :all_handlers_finished? }
        end
      end
    end
  end
end
