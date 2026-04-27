# frozen_string_literal: true

module RuboCop
  module Cop
    module Temporalio
      # Checks that `encode` and `decode` methods in `Temporalio::Converters::PayloadCodec`
      # subclasses do not mutate existing payload objects. These methods must return
      # new payload objects rather than modifying the ones passed in.
      #
      # @example
      #   # bad
      #   class MyCodec < Temporalio::Converters::PayloadCodec
      #     def encode(payloads)
      #       payloads.each { |p| p.data = transform(p.data) }
      #       payloads
      #     end
      #   end
      #
      #   # good
      #   class MyCodec < Temporalio::Converters::PayloadCodec
      #     def encode(payloads)
      #       payloads.map { |p| Temporalio::Api::Common::V1::Payload.new(data: transform(p.data)) }
      #     end
      #   end
      class PayloadCodecNoMutation < RuboCop::Cop::Base
        MSG = "Do not mutate payload objects in `%<method>s`; return new payload instances instead."

        def_node_matcher :codec_class?, <<~PATTERN
          (const (const (const {nil? cbase} :Temporalio) :Converters) :PayloadCodec)
        PATTERN

        def on_class(node)
          return unless codec_class?(node.parent_class)

          node.body&.each_node(:def) do |def_node|
            next unless %i[encode decode].include?(def_node.method_name)

            check_for_mutations(def_node)
          end
        end

        private

        def check_for_mutations(def_node)
          method_name = def_node.method_name

          def_node.each_node(:send) do |send_node|
            # Look for attribute assignment patterns: receiver.attr = value
            # In AST this is a send node with method ending in '='
            next unless send_node.method_name.to_s.end_with?("=")
            next if send_node.receiver.nil?
            # Only flag when the receiver is a local var, not self
            next unless send_node.receiver.lvar_type?

            add_offense(send_node, message: format(MSG, method: method_name))
          end
        end
      end
    end
  end
end
