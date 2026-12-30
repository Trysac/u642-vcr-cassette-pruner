# frozen_string_literal: true

module Trysac
  module VcrCassettePruner
    # The commands: find unused cassettes and secrets, and clean them.
    #
    # Nothing on the disk changes without `apply: true`.
    module CassettePruner
      # @param cassettes_dir [String] the `cassette_library_dir` of VCR
      # @param source_files [Array<String>] the Ruby files that may use cassettes, helpers included
      # @return [Report] the lists `used`, `possible`, `unused` and `dynamic`
      # @raise [InvalidSourceError] when a source has a syntax error
      # @raise [ArgumentError] when there is no folder or no source
      def self.unused(cassettes_dir:, source_files:)
        raise ArgumentError, "no folder #{cassettes_dir}" unless File.directory?(cassettes_dir)
        raise ArgumentError, "no source files: each cassette would be unused" if source_files.empty?

        uses = source_files.flat_map { |file| SourceVisitor.scan(file) }
        index = UsageIndex.new(uses)
        groups = Dir.glob("**/*.yml", base: cassettes_dir).sort.group_by { |path| index.status(path) }
        Report.new(**groups, dynamic: uses.reject(&:exact))
      end

      # Moves the unused cassettes to a folder.
      #
      # @param cassettes_dir [String] the `cassette_library_dir` of VCR
      # @param source_files [Array<String>] the Ruby files that may use cassettes
      # @param trash [String] the folder that gets the files, outside `cassettes_dir`
      # @param apply [Boolean] whether to move them; without it the report only lists the changes
      # @return [Report] the lists of {unused} and `changes`
      def self.prune(cassettes_dir:, source_files:, trash:, apply: false)
        report = unused(cassettes_dir:, source_files:)
        bin = Trash.new(cassettes_dir, trash)
        changes = report.unused.map { |path| bin.plan(path) }
        report.unused.each { |path| bin.move(path) } if apply
        report.with(changes:)
      end

      # @param cassette_files [Array<String>] the cassettes to search
      # @param keys [Array<String>] more names whose value is a secret, for example `["email"]`
      # @return [Report] the lists `secrets`, `unchecked` and `invalid`
      def self.secrets(cassette_files:, keys: [])
        cassettes, invalid = load(cassette_files)
        walker = SecretWalker.new(SensitiveNames.new(keys))
        found = cassettes.flat_map { |file, cassette| findings(walker, file, cassette) }
        unchecked = cassettes.flat_map do |file, cassette|
          walker.compressed(cassette.data).map { |path| "#{file}:#{cassette.line(path)}" }
        end
        Report.new(secrets: found, unchecked:, invalid:)
      end

      # Puts marks in the place of the secrets.
      #
      # @param cassette_files [Array<String>] the cassettes to clean, all together so that a secret has one mark
      # @param keys [Array<String>] more names whose value is a secret
      # @param apply [Boolean] whether to write the files; without it the report only lists the changes
      # @return [Report] the lists of {secrets} and `changes`
      def self.redact(cassette_files:, keys: [], apply: false)
        cassettes, = load(cassette_files)
        changed = clean(cassettes, Redactor.new(keys:))
        report = secrets(cassette_files:, keys:).with(changes: changed.keys.map { |file| "redact #{file}" })
        changed.each { |file, text| write(file, text) } if apply
        report
      end

      # @return [Hash<String, String>] the new text of each file that changes
      def self.clean(cassettes, redactor)
        cassettes.each_value { |cassette| redactor.learn(cassette) }
        texts = cassettes.transform_values { |cassette| redactor.redact(cassette) }
        texts.reject { |file, text| text == cassettes[file].text }
      end

      # @return [Array(Hash, Array<String>)] the cassettes by file, and the files that are not cassettes
      def self.load(files)
        invalid = []
        cassettes = files.uniq.each_with_object({}) do |file, result|
          result[file] = Cassette.read(file)
        rescue InvalidCassetteError => e
          invalid << "#{file}: #{e.message}"
        end
        [cassettes, invalid]
      end

      # @return [Array<SecretFinding>] the secrets of one cassette
      def self.findings(walker, file, cassette)
        found = []
        walker.map(cassette.data) do |place|
          preview = SecretFinding.preview(place.value)
          found << SecretFinding.new(kind: place.kind, file:, line: cassette.line(place.path), preview:)
          nil
        end
        found.sort_by(&:line)
      end

      # A stop in the middle leaves the old file complete.
      def self.write(file, text)
        copy = "#{file}.tmp"
        File.binwrite(copy, text)
        File.chmod(File.stat(file).mode, copy)
        File.rename(copy, file)
      end
      private_class_method :clean, :load, :findings, :write
    end
  end
end
