# frozen_string_literal: true

module RuboCop
  module Cop
    module Temporalio
      # Checks for `rand`, `Random.rand`, or `SecureRandom.*` calls inside
      # Temporal workflow definitions. These are non-deterministic across replays.
      # Use `Temporalio::Workflow.random` instead.
      #
      # @example
      #   # bad
      #   class MyWorkflow < Temporalio::Workflow::Definition
      #     def execute
      #       rand
      #       rand(10)
      #       Random.rand
      #       SecureRandom.uuid
      #     end
      #   end
      #
      #   # good
      #   class MyWorkflow < Temporalio::Workflow::Definition
      #     def execute
      #       Temporalio::Workflow.random.rand
      #       Temporalio::Workflow.random.rand(10)
      #     end
      #   end
      class WorkflowNoRandom < RuboCop::Cop::Base
        extend AutoCorrector

        MSG_RAND = "Use `Temporalio::Workflow.random.rand` instead of `%<original>s` inside a Temporal workflow."
        MSG_SECURE_RANDOM = "Avoid `SecureRandom` inside a Temporal workflow; use `Temporalio::Workflow.random` instead."

        RESTRICT_ON_SEND = %i[rand uuid hex bytes base64 urlsafe_base64 random_bytes random_number alphanumeric].freeze

        def_node_matcher :workflow_superclass?, <<~PATTERN
          (const (const (const {nil? cbase} :Temporalio) :Workflow) :Definition)
        PATTERN

        def on_class(node)
          return unless workflow_superclass?(node.parent_class)

          node.body&.each_node(:send) do |send_node|
            if bare_rand?(send_node) || random_rand?(send_node)
              handle_rand(send_node)
            elsif secure_random?(send_node)
              add_offense(send_node, message: MSG_SECURE_RANDOM)
            end
          end
        end

        private

        def bare_rand?(node)
          node.method_name == :rand && node.receiver.nil?
        end

        def random_rand?(node)
          node.method_name == :rand &&
            node.receiver&.const_type? &&
            node.receiver.short_name == :Random
        end

        def secure_random?(node)
          node.receiver&.const_type? &&
            node.receiver.short_name == :SecureRandom
        end

        def handle_rand(node)
          original = node.source
          add_offense(node, message: format(MSG_RAND, original: original)) do |corrector|
            args_source = node.arguments.map(&:source).join(", ")
            replacement = if args_source.empty?
              "Temporalio::Workflow.random.rand"
            else
              "Temporalio::Workflow.random.rand(#{args_source})"
            end
            corrector.replace(node, replacement)
          end
        end
      end
    end
  end
end
