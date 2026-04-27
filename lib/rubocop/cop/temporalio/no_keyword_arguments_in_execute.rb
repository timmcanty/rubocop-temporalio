# frozen_string_literal: true

module RuboCop
  module Cop
    module Temporalio
      # Checks that `execute` methods on Temporal workflow and activity classes
      # do not use keyword arguments. The Temporal Ruby SDK raises an error at
      # worker registration time if keyword arguments are present.
      #
      # @example
      #   # bad
      #   class MyActivity < Temporalio::Activity::Definition
      #     def execute(user_id:, name:)
      #     end
      #   end
      #
      #   # good
      #   class MyActivity < Temporalio::Activity::Definition
      #     def execute(user_id, name)
      #     end
      #   end
      #
      #   # also good (single hash arg)
      #   class MyActivity < Temporalio::Activity::Definition
      #     def execute(params)
      #     end
      #   end
      class NoKeywordArgumentsInExecute < RuboCop::Cop::Base
        MSG = "Temporal `execute` methods must not use keyword arguments; the SDK forbids them."

        def_node_matcher :temporal_class?, <<~PATTERN
          {
            (const (const (const {nil? cbase} :Temporalio) :Workflow) :Definition)
            (const (const (const {nil? cbase} :Temporalio) :Activity) :Definition)
          }
        PATTERN

        def on_class(node)
          return unless temporal_class?(node.parent_class)

          node.body&.each_node(:def) do |def_node|
            next unless def_node.method_name == :execute
            next unless has_keyword_args?(def_node)

            add_offense(def_node)
          end
        end

        private

        def has_keyword_args?(def_node)
          def_node.arguments.any? { |arg| arg.kwarg_type? || arg.kwoptarg_type? || arg.kwrestarg_type? }
        end
      end
    end
  end
end
