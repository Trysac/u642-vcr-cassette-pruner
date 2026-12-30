# frozen_string_literal: true

require "fileutils"

module Trysac
  module VcrCassettePruner
    # Moves cassettes to a folder, with the same relative path, and never over another file.
    class Trash
      # @param cassettes_dir [String] the folder of the cassettes
      # @param folder [String] where the files go; it cannot be inside the folder of the cassettes
      # @raise [ArgumentError] when it is inside
      def initialize(cassettes_dir, folder)
        inside = "#{File.expand_path(folder)}/".start_with?("#{File.expand_path(cassettes_dir)}/")
        raise ArgumentError, "the trash #{folder} is inside #{cassettes_dir}" if inside

        @cassettes_dir = cassettes_dir
        @folder = folder
      end

      # @param path [String] a path inside the folder of the cassettes
      # @return [String] what {#move} does with it
      def plan(path)
        target = File.join(@folder, path)
        taken?(target) ? "keep #{path}: #{target} exists" : "move #{path} -> #{target}"
      end

      # @param path [String] a path inside the folder of the cassettes
      # @return [void]
      def move(path)
        target = File.join(@folder, path)
        return if taken?(target)

        FileUtils.mkdir_p(File.dirname(target))
        FileUtils.mv(File.join(@cassettes_dir, path), target)
      end

      private

      def taken?(target)
        File.exist?(target) || File.symlink?(target)
      end
    end
  end
end
