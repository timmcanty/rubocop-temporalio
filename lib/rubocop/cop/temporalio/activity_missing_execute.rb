# frozen_string_literal: true

module RuboCop
  module Cop
    module Temporalio
      # Checks that Temporal activity classes define an `execute` instance method.
      # The Temporal Ruby SDK raises `NotImplementedError` at runtime if `execute`
      # is missing. Common mistakes include naming it `run`, `call`, or `perform`.
      #
      # @example
      #   # bad
      #   class MyActivity < Temporalio::Activity::Definition
      #     def perform(args)
      #       # wrong method name
      #     end
      #   end
      #
      #   # good
      #   class MyActivity < Temporalio::Activity::Definition
      #     def execute(args)
      #     end
      #   end
      class ActivityMissingExecute < RuboCop::Cop::Base
        MSG = "Temporal activity `%<name>s` must define an `execute` instance method."

        def_node_matcher :activity_class?, <<~PATTERN
          (const (const (const {nil? cbase} :Temporalio) :Activity) :Definition)
        PATTERN

        def on_class(node)
          return unless activity_class?(node.parent_class)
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
