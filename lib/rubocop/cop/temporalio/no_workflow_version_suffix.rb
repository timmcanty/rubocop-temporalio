# frozen_string_literal: true

module RuboCop
  module Cop
    module Temporalio
      # Checks for Temporal workflow class names with version suffixes like `V2`,
      # `V3`, or `Version2`. Creating versioned workflow classes is an anti-pattern;
      # use `Temporalio::Workflow.patched` and `deprecate_patch` instead.
      #
      # @example
      #   # bad
      #   class MyWorkflowV2 < Temporalio::Workflow::Definition
      #   end
      #
      #   # bad
      #   class MyWorkflowVersion3 < Temporalio::Workflow::Definition
      #   end
      #
      #   # good — use patched/deprecate_patch inside the original workflow
      #   class MyWorkflow < Temporalio::Workflow::Definition
      #     def execute
      #       if Temporalio::Workflow.patched("my-change")
      #         new_behavior
      #       else
      #         old_behavior
      #       end
      #     end
      #   end
      class NoWorkflowVersionSuffix < RuboCop::Cop::Base
        MSG = "Avoid version suffixes in workflow class names (`%<name>s`). " \
              "Use `Temporalio::Workflow.patched` / `deprecate_patch` instead."

        VERSION_SUFFIX_PATTERN = /V\d+\z|Version\d+\z/.freeze

        def_node_matcher :workflow_superclass?, <<~PATTERN
          (const (const (const {nil? cbase} :Temporalio) :Workflow) :Definition)
        PATTERN

        def on_class(node)
          return unless workflow_superclass?(node.parent_class)

          class_name = node.identifier.short_name.to_s
          return unless VERSION_SUFFIX_PATTERN.match?(class_name)

          add_offense(node.identifier, message: format(MSG, name: class_name))
        end
      end
    end
  end
end
