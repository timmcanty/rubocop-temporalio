# frozen_string_literal: true

module RuboCop
  module Cop
    module Temporalio
      # Checks that `Temporalio::Workflow.execute_activity` and
      # `execute_local_activity` calls include at least one timeout option:
      # `schedule_to_close_timeout` or `start_to_close_timeout`.
      # The SDK raises an error at runtime if neither is present.
      #
      # @example
      #   # bad
      #   Temporalio::Workflow.execute_activity(MyActivity, args)
      #
      #   # bad
      #   Temporalio::Workflow.execute_local_activity(MyActivity)
      #
      #   # good
      #   Temporalio::Workflow.execute_activity(MyActivity, args,
      #     schedule_to_close_timeout: 300)
      #
      #   # good
      #   Temporalio::Workflow.execute_activity(MyActivity, args,
      #     start_to_close_timeout: 60)
      class ActivityTimeoutRequired < RuboCop::Cop::Base
        MSG = "`%<method>s` must include `schedule_to_close_timeout:` or `start_to_close_timeout:`."

        RESTRICT_ON_SEND = %i[execute_activity execute_local_activity].freeze

        TIMEOUT_KEYS = %i[schedule_to_close_timeout start_to_close_timeout].freeze

        def on_send(node)
          return unless temporalio_workflow_send?(node)
          return if has_timeout_option?(node)

          add_offense(node, message: format(MSG, method: node.method_name))
        end

        private

        def temporalio_workflow_send?(node)
          receiver = node.receiver
          return false unless receiver&.const_type?
          return false unless receiver.short_name == :Workflow

          namespace = receiver.namespace
          return false unless namespace&.const_type?
          return false unless namespace.short_name == :Temporalio

          true
        end

        def has_timeout_option?(node)
          node.arguments.any? do |arg|
            next false unless arg.hash_type?

            arg.pairs.any? do |pair|
              pair.key.sym_type? && TIMEOUT_KEYS.include?(pair.key.value)
            end
          end
        end
      end
    end
  end
end
