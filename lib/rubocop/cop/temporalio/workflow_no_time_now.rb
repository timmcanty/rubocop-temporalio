# frozen_string_literal: true

module RuboCop
  module Cop
    module Temporalio
      # Checks for `Time.now`, `Time.new`, or `DateTime.now` calls inside Temporal
      # workflow definitions. These return wall-clock time which differs across replays,
      # making the workflow non-deterministic. Use `Temporalio::Workflow.now` instead.
      #
      # @example
      #   # bad
      #   class MyWorkflow < Temporalio::Workflow::Definition
      #     def execute
      #       Time.now
      #       DateTime.now
      #     end
      #   end
      #
      #   # good
      #   class MyWorkflow < Temporalio::Workflow::Definition
      #     def execute
      #       Temporalio::Workflow.now
      #     end
      #   end
      class WorkflowNoTimeNow < RuboCop::Cop::Base
        extend AutoCorrector

        MSG = "Use `Temporalio::Workflow.now` instead of `%<original>s` inside a Temporal workflow."
        RESTRICT_ON_SEND = %i[now new].freeze

        TIME_CLASSES = %i[Time DateTime].freeze

        def_node_matcher :workflow_superclass?, <<~PATTERN
          (const (const (const {nil? cbase} :Temporalio) :Workflow) :Definition)
        PATTERN

        def on_class(node)
          return unless workflow_superclass?(node.parent_class)

          node.body&.each_node(:send) do |send_node|
            next unless time_now_call?(send_node)

            original = send_node.source
            add_offense(send_node, message: format(MSG, original: original)) do |corrector|
              corrector.replace(send_node, "Temporalio::Workflow.now")
            end
          end
        end

        private

        def time_now_call?(node)
          return false unless node.receiver&.const_type?

          class_name = node.receiver.short_name
          return false unless TIME_CLASSES.include?(class_name)

          (class_name == :Time && node.method_name == :now) ||
            (class_name == :Time && node.method_name == :new && node.arguments.empty?) ||
            (class_name == :DateTime && node.method_name == :now)
        end
      end
    end
  end
end
