# frozen_string_literal: true

require "json"
require "socket"

# A small HTTP server on this computer, so that VCR can record without the network.
class LocalApi
  # Path => headers and body of the answer. Each secret here is invented.
  ANSWERS = {
    "/users" => [{ "Content-Type" => "application/json" }, JSON.generate(users: ["Ana"])],
    "/search" => [{ "Content-Type" => "application/json" }, JSON.generate(found: 2)],
    "/login" => [
      { "Content-Type" => "application/json" },
      JSON.generate(token: "invented-token", access_token: "invented-access", expires_in: 3600)
    ],
    "/session" => [
      { "Content-Type" => "text/plain", "Set-Cookie" => "session=invented-session; Path=/; HttpOnly" }, "welcome"
    ]
  }.freeze

  # Runs the block with the address of a server that stops at the end.
  def self.open
    server = TCPServer.new("127.0.0.1", 0)
    thread = Thread.new { loop { answer(server.accept) } }
    yield "http://127.0.0.1:#{server.addr[1]}"
  ensure
    thread&.kill&.join
    server&.close
  end

  def self.answer(socket)
    path = socket.gets.split[1][/\A[^?]+/]
    size = 0
    while (line = socket.gets) && line != "\r\n"
      size = line[/\d+/].to_i if line.downcase.start_with?("content-length:")
    end
    socket.read(size)
    socket.write(response(*ANSWERS.fetch(path)))
  ensure
    socket.close
  end

  def self.response(headers, body)
    lines = headers.merge("Content-Length" => body.bytesize, "Connection" => "close").map { |pair| pair.join(": ") }
    ["HTTP/1.1 200 OK", *lines, "", body].join("\r\n")
  end
  private_class_method :answer, :response
end
