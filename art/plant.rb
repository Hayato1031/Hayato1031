# frozen_string_literal: true

# Plants one seed for a visitor: adds them to art/data/seeds.json, once each.
#
#   ruby art/plant.rb LOGIN     # prints "planted N" or "already"
require "json"
require "date"

login = ARGV.fetch(0)
abort "not a GitHub login" unless login.match?(/\A[A-Za-z0-9](?:[A-Za-z0-9-]{0,38})\z/)

path = File.expand_path("data/seeds.json", __dir__)
data = JSON.parse(File.read(path))
if data["seeds"].any? { |seed| seed["login"].casecmp?(login) }
  puts "already"
else
  data["seeds"] << { "login" => login, "at" => Date.today.iso8601 }
  File.write(path, JSON.pretty_generate(data) + "\n")
  puts "planted #{data["seeds"].size}"
end
