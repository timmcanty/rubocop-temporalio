# frozen_string_literal: true

module RuboCop
  module Cop
    module Temporalio
      # Checks that Temporal activity `execute` methods call `heartbeat` at least once.
      # Long-running activities should heartbeat regularly so the Temporal server can
      # detect worker failure and support cancellation.
      #
      # This cop is disabled by default since not all activities are long-running.
      # Enable it for activities that are known to be long-running.
      #
      # @example
      #   # bad
      #   class MyActivity < Temporalio::Activity::Definition
      #     def execute
      #       do_long_running_work
      #     end
      #   end
      #
      #   # good
      #   class MyActivity < Temporalio::Activity::Definition
      #     def execute
      #       Temporalio::Activity::Context.current.heartbeat
      #       do_long_running_work
      #     end
      #   end
      class ActivityHeartbeat < RuboCop::Cop::Base
        MSG = "Activity `%<name>s` should call `heartbeat` to support cancellation and failure detection."

        def_node_matcher :activity_class?, <<~PATTERN
          (const (const (const {nil? cbase} :Temporalio) :Activity) :Definition)
        PATTERN

        def on_class(node)
          return unless activity_class?(node.parent_class)

          node.body&.each_node(:def) do |def_node|
            next unless def_node.method_name == :execute
            next if calls_heartbeat?(def_node)

            add_offense(def_node, message: format(MSG, name: def_node.method_name))
          end
        end

        private

        def calls_heartbeat?(def_node)
          def_node.each_node(:send).any? { |n| n.method_name == :heartbeat }
        end
      end
    end
  end
end
