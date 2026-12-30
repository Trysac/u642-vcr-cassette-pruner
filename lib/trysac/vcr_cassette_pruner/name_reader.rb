# frozen_string_literal: true

require "prism"

module Trysac
  module VcrCassettePruner
    # Reads the text of an expression without running it.
    module NameReader
      # @param node [Prism::Node, nil] the expression that gives a name
      # @return [Array(String, Boolean)] the text known, and whether it is the whole name
      def self.read(node)
        case node
        when Prism::StringNode, Prism::SymbolNode then [node.unescaped, true]
        when Prism::InterpolatedStringNode then interpolated(node)
        when Prism::CallNode then [node.name == :+ ? read(node.receiver).first : "", false]
        else ["", false]
        end
      end

      # @param node [Prism::InterpolatedStringNode]
      # @return [Array(String, Boolean)] the text before the first interpolation
      def self.interpolated(node)
        fixed = node.parts.take_while { |part| part.is_a?(Prism::StringNode) }
        [fixed.map(&:unescaped).join, fixed.size == node.parts.size]
      end
      private_class_method :interpolated
    end
  end
end
