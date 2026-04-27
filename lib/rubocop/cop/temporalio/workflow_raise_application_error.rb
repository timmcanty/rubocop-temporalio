# frozen_string_literal: true

module RuboCop
  module Cop
    module Temporalio
      # Checks for `raise` calls inside Temporal workflow rescue blocks that raise
      # a non-ApplicationError type. Only `Temporalio::Error::ApplicationError`
      # intentionally fails a workflow; raising other exceptions causes a task retry.
      #
      # @example
      #   # bad
      #   class MyWorkflow < Temporalio::Workflow::Definition
      #     def execute
      #       do_work
      #     rescue StandardError => e
      #       raise RuntimeError, "something went wrong"
      #     end
      #   end
      #
      #   # good
      #   class MyWorkflow < Temporalio::Workflow::Definition
      #     def execute
      #       do_work
      #     rescue StandardError => e
      #       raise Temporalio::Error::ApplicationError, "something went wrong"
      #     end
      #   end
      class WorkflowRaiseApplicationError < RuboCop::Cop::Base
        MSG = "Raise `Temporalio::Error::ApplicationError` to intentionally fail a workflow; " \
              "raising other exceptions causes a task retry instead."

        def_node_matcher :workflow_superclass?, <<~PATTERN
          (const (const (const {nil? cbase} :Temporalio) :Workflow) :Definition)
        PATTERN

        def_node_matcher :application_error?, <<~PATTERN
          (const (const (const {nil? cbase} :Temporalio) :Error) :ApplicationError)
        PATTERN

        def on_class(node)
          return unless workflow_superclass?(node.parent_class)

          node.each_node(:resbody) do |resbody|
            resbody.each_node(:send) do |send_node|
              next unless send_node.method_name == :raise

              check_raise(send_node)
            end
          end
        end

        private

        def check_raise(node)
          # raise with no args (bare re-raise) is fine
          return if node.arguments.empty?

          exception_node = node.first_argument
          # If it's a const node, check if it's ApplicationError
          return unless exception_node.const_type?
          return if application_error?(exception_node)
          # Also allow subclass patterns like MyAppError (we can't know the inheritance)
          # Only flag clearly stdlib/known-bad exception types
          return unless flaggable_exception?(exception_node)

          add_offense(node)
        end

        FLAGGABLE_EXCEPTIONS = %i[
          RuntimeError StandardError ArgumentError TypeError NameError
          KeyError RangeError IOError ZeroDivisionError
        ].freeze

        def flaggable_exception?(const_node)
          # Only flag if it's a simple (non-namespaced) constant that's a known stdlib exception
          const_node.namespace.nil? && FLAGGABLE_EXCEPTIONS.include?(const_node.short_name)
        end
      end
    end
  end
end
