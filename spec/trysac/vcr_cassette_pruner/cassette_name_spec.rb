# frozen_string_literal: true

require "spec_helper"
require_relative "../../support/vcr"

RSpec.describe Trysac::VcrCassettePruner::CassetteName do
  let(:names) do
    {
      "Users list!" => "Users_list_.yml",
      "users/list" => "users/list.yml",
      "v1.2 login" => "v1_2_login.yml",
      "a: b, c" => "a_b_c.yml",
      "año nuevo" => "año_nuevo.yml",
      "dash-and_line" => "dash-and_line.yml"
    }
  end

  it "gives the file names of a table of `6` cases" do
    expect(names.size).to eq(6)
    expect(names.keys.to_h { |name| [name, described_class.file_for(name)] }).to eq(names)
  end

  it "agrees with the files that the real VCR writes to the disk" do
    in_project do |dir|
      storage = VCR::Cassette::Persisters::FileSystem
      storage.storage_location = dir
      names.each_key { |name| storage["#{name}.yml"] = "text" }
      expect(Dir.glob("**/*.yml", base: dir)).to match_array(names.values)
    end
  end
end
