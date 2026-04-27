# frozen_string_literal: true

module RuboCop
  module Cop
    module Temporalio
      # Checks that Temporal activity `execute` methods use a single argument
      # rather than multiple positional arguments. Using a single hash or object
      # argument makes it easier to add parameters without breaking callers.
      #
      # This cop is advisory — it is disabled by default and can be enabled
      # in projects that want to enforce this convention.
      #
      # @example
      #   # bad
      #   class MyActivity < Temporalio::Activity::Definition
      #     def execute(user_id, name, email)
      #     end
      #   end
      #
      #   # good
      #   class MyActivity < Temporalio::Activity::Definition
      #     def execute(params)
      #     end
      #   end
      class ActivitySingleArgument < RuboCop::Cop::Base
        MSG = "Temporal activity `execute` should take a single argument for forward compatibility."

        def_node_matcher :activity_class?, <<~PATTERN
          (const (const (const {nil? cbase} :Temporalio) :Activity) :Definition)
        PATTERN

        def on_class(node)
          return unless activity_class?(node.parent_class)

          node.body&.each_node(:def) do |def_node|
            next unless def_node.method_name == :execute

            positional_args = def_node.arguments.select { |a| a.arg_type? || a.optarg_type? }
            next if positional_args.length <= 1

            add_offense(def_node)
          end
        end
      end
    end
  end
end
