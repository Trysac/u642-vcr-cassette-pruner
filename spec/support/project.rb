# frozen_string_literal: true

# A project in a temporary folder, with cassettes and the Ruby files that use them.
module Project
  FIXTURES = File.expand_path("../fixtures/cassettes", __dir__)
  EMPTY = "---\nhttp_interactions: []\nrecorded_with: VCR 6.4.1\n"

  # Runs the block inside a new temporary folder.
  def in_project
    Dir.mktmpdir { |dir| Dir.chdir(dir) { yield dir } }
  end

  def write(path, text)
    FileUtils.mkdir_p(File.dirname(path))
    File.binwrite(path, text)
    path
  end

  # Copies the four recorded cassettes to the project.
  def copy_fixtures
    FileUtils.mkdir_p("spec")
    FileUtils.cp_r(FIXTURES, "spec/cassettes")
    Dir.glob("spec/cassettes/*.yml")
  end

  # The SHA-256 of all the files of the project.
  def digests
    Dir.glob("**/*").select { |path| File.file?(path) }.to_h { |path| [path, Digest::SHA256.file(path).hexdigest] }
  end

  # The YAML of a cassette with one request.
  def cassette(headers: {}, body: "", uri: "http://api.example.test/", body_key: "string")
    request = { "method" => "post", "uri" => uri, "headers" => headers,
                "body" => { "encoding" => "UTF-8", body_key => body } }
    YAML.dump("http_interactions" => [{ "request" => request }], "recorded_with" => "VCR 6.4.1")
  end

  def request_of(text)
    YAML.safe_load(text)["http_interactions"].first["request"]
  end
end
