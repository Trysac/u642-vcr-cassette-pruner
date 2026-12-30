# frozen_string_literal: true

require "prism"

module Trysac
  module VcrCassettePruner
    # Collects the cassettes that one Ruby file uses, from its syntax tree.
    #
    # A name that is not a plain string is kept as the part that is known. Metadata without a name (`:vcr`) gets its
    # name from the descriptions of the specs, so the description of the outermost group is the part that is known.
    class SourceVisitor < Prism::Visitor
      # Methods whose first argument is the name of a cassette.
      CASSETTE_CALLS = %i[use_cassette insert_cassette].freeze
      # Methods that open a group of specs with a description.
      GROUPS = %i[describe context feature fdescribe xdescribe fcontext xcontext].freeze
      # Methods that take metadata as a filter, not as a use.
      HOOKS = %i[before after around prepend_before append_after append_before prepend_after].freeze

      # @param file [String] the path of a Ruby file
      # @return [Array<CassetteUse>] its uses in order
      # @raise [InvalidSourceError] when the file has a syntax error
      def self.scan(file)
        result = Prism.parse_file(file)
        problem = result.errors.first
        raise InvalidSourceError, "#{file}:#{problem.location.start_line}: #{problem.message}" if problem

        new(file).tap { |visitor| result.value.accept(visitor) }.uses
      end

      # @return [Array<CassetteUse>] the uses found until now
      attr_reader :uses

      # @param file [String] the path to write in each use
      def initialize(file)
        super()
        @file = file
        @uses = []
        @blocks = []
        @modules = 0
      end

      # @param node [Prism::CallNode]
      # @return [void]
      def visit_call_node(node)
        read_names(node, node.arguments&.arguments.to_a)
        read_metadata(node, node.arguments&.arguments.to_a)
        @blocks.push(node) if node.block
        super
        @blocks.pop if node.block
      end

      # @param node [Prism::ModuleNode]
      # @return [void]
      def visit_module_node(node)
        @modules += 1
        super
        @modules -= 1
      end

      private

      def read_names(node, arguments)
        return if arguments.empty?

        add(node, *NameReader.read(arguments.first)) if CASSETTE_CALLS.include?(node.name)
        read_list(node, arguments.first) if node.name == :use_cassettes
      end

      # `use_cassettes([{ name: "a" }, { name: "b" }])`
      def read_list(node, list)
        items = list.is_a?(Prism::ArrayNode) ? list.elements : [nil]
        items.each { |item| add(node, *NameReader.read(value_of(item, "name"))) }
      end

      def read_metadata(node, arguments)
        return add_metadata(node, arguments.last) if node.name == :[]= && symbol?(arguments.first, "vcr")

        value = value_of(arguments.last, "vcr")
        return add_metadata(node, value) if value_of(value, "cassette_name")

        add_metadata(node, value) if spec?(node) && (value || flag?(arguments))
      end

      def spec?(node)
        !node.block.nil? && !HOOKS.include?(node.name)
      end

      def flag?(arguments)
        arguments.drop(1).any? { |argument| symbol?(argument, "vcr") }
      end

      def add_metadata(node, value)
        case value
        when Prism::FalseNode, Prism::NilNode then nil
        when nil, Prism::TrueNode then add(node, description(node), false)
        when Prism::HashNode then add_options(node, value)
        else add(node, *NameReader.read(value))
        end
      end

      def add_options(node, options)
        name = value_of(options, "cassette_name")
        return add(node, *NameReader.read(name)) if name

        plain = options.elements.all?(Prism::AssocNode)
        add(node, plain ? description(node) : "", false)
      end

      def description(node)
        group = @blocks.first || node
        return "" unless GROUPS.include?(group.name)

        case (subject = group.arguments&.arguments&.first)
        when Prism::ConstantReadNode, Prism::ConstantPathNode
          @modules.zero? ? subject.slice.delete_prefix("::") : ""
        else NameReader.read(subject).first
        end
      end

      def value_of(hash, key)
        return unless hash.is_a?(Prism::HashNode) || hash.is_a?(Prism::KeywordHashNode)

        hash.elements.grep(Prism::AssocNode).find { |pair| symbol?(pair.key, key) }&.value
      end

      def symbol?(node, text)
        node.is_a?(Prism::SymbolNode) && node.unescaped == text
      end

      def add(node, name, exact)
        @uses << CassetteUse.new(name:, exact:, file: @file, line: node.location.start_line)
      end
    end
  end
end
