# frozen_string_literal: true

module RuboCop
  module Cop
    module Temporalio
      # Checks that methods decorated with `workflow_query` in Temporal workflow
      # classes do not perform instance variable assignment. Query handlers must
      # be read-only and side-effect free.
      #
      # @example
      #   # bad
      #   class MyWorkflow < Temporalio::Workflow::Definition
      #     workflow_query
      #     def status
      #       @count += 1
      #       @count
      #     end
      #   end
      #
      #   # good
      #   class MyWorkflow < Temporalio::Workflow::Definition
      #     workflow_query
      #     def status
      #       @count
      #     end
      #   end
      class QueryHandlerNoSideEffects < RuboCop::Cop::Base
        MSG = "Query handler `%<name>s` must not mutate state; query handlers must be read-only."

        def_node_matcher :workflow_superclass?, <<~PATTERN
          (const (const (const {nil? cbase} :Temporalio) :Workflow) :Definition)
        PATTERN

        def_node_matcher :workflow_query_call?, <<~PATTERN
          (send {nil? self} :workflow_query ...)
        PATTERN

        def on_class(node)
          return unless workflow_superclass?(node.parent_class)
          return unless node.body

          children = node.body.begin_type? ? node.body.children : [node.body]

          children.each_with_index do |child, idx|
            next unless workflow_query_call?(child)

            # Find the next def node
            next_def = children[idx + 1..]&.find(&:def_type?)
            check_query_method(next_def) if next_def
          end
        end

        private

        def check_query_method(def_node)
          def_node.each_node(:ivasgn, :op_asgn) do |assign_node|
            if assign_node.op_asgn_type?
              # @count += 1 — flag the whole op_asgn node if its target is an ivar
              next unless assign_node.children.first.ivasgn_type?

              add_offense(assign_node, message: format(MSG, name: def_node.method_name))
            elsif assign_node.ivasgn_type?
              # Skip bare ivasgn nodes that are the target inside an op_asgn
              next if assign_node.parent&.op_asgn_type?

              add_offense(assign_node, message: format(MSG, name: def_node.method_name))
            end
          end
        end
      end
    end
  end
end
