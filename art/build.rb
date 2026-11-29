# frozen_string_literal: true

# Draws every picture on this profile into assets/.
#
#   bundle install
#   bundle exec ruby art/build.rb          # all of them
#   bundle exec ruby art/build.rb hero     # only some
require_relative "studio"

Dir[File.join(__dir__, "sketches", "*.rb")].sort.each { |sketch| require sketch }

Studio.build(File.expand_path("../assets", __dir__), only: ARGV.empty? ? nil : ARGV)
