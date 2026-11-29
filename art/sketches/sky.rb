# frozen_string_literal: true

require "json"
require "date"
require "time"

# Every star my repositories have received, as a constellation: left to right
# in the order they came, joined by one thread. asobi's are the big ones, the
# newest is red.
Studio.piece("sky", 1200, 460, label: "Every star my repositories have received, drawn as a constellation in the order they came") do |c, t|
  data = JSON.parse(File.read(File.expand_path("../data/activity.json", __dir__)))
  stars = data.fetch("stars")
  last = Date.parse(data.fetch("as_of"))
  left = 470
  width = 670
  points = stars.each_with_index.map do |star, i|
    x = left + width * (i + 0.5) / stars.size
    y = 110 + 250 * ((Math.sin(i * 12.9898 + 1) * 43_758.5453) % 1) # the same sky every time
    [x.round(1), y.round(1)]
  end

  c.card(round: 26) do
    dust = circle(0.9).repeat(90).scattered(over: [1200, 460], seed: 3).colored(t.sub)
    c.one_by_one(dust, loop: Studio.fade(every: 5, to: 0.1), at: [600, 230])
    thread = points.each_cons(2).map { |(x1, y1), (x2, y2)| %(M#{x1} #{y1}L#{x2} #{y2}) }.join
    c.raw(%(<path d="#{thread}" fill="none" stroke="#{t.sub}" stroke-width="0.8" opacity="0.6"/>))
    points.each_with_index do |(x, y), i|
      newest = i == points.size - 1
      asobi = stars[i]["repo"] == "asobi"
      shape = star(points: 4, radius: asobi ? 9 : 6, inner: asobi ? 2.2 : 1.6)
      c.place(shape.colored(newest ? t.ruby : t.ink), at: [x, y], loop: Studio.pulse(every: 3, to: 1.35), into: i * 0.4)
      next unless newest

      ripple = Studio.animate("ripple", every: 3) { |n| { scale: 1 + n * 5, opacity: (1 - n)**1.6 } }
      c.place(ring(radius: 6, thickness: 0.6).colored(t.ruby), at: [x, y], loop: ripple)
    end
  end

  c.text("STARS RECEIVED", x: 74, y: 104, size: 15, fill: t.sub, weight: 500, font: Studio::MONO, spacing: "0.12em")
  c.text(stars.size.to_s, x: 66, y: 250, size: 150, weight: 800, spacing: "-0.04em")
  asobi = stars.count { _1["repo"] == "asobi" }
  c.text("#{asobi} of them on asobi,", x: 76, y: 300, size: 22, weight: 700)
  c.text("in its first #{(last - Date.new(2026, 11, 11)).to_i + 1} days.", x: 76, y: 332, size: 22, weight: 700)
  if (downloads = data["asobi_downloads"])
    c.text("#{downloads.to_s.reverse.scan(/\d{1,3}/).join(",").reverse} downloads on RubyGems", x: 76, y: 380, size: 17,
                                                                                               fill: t.sub, font: Studio::MONO)
  end
end

# The latest commit, with a light that keeps blinking.
Studio.piece("now", 1200, 120, label: "When my latest commit landed") do |c, t|
  data = JSON.parse(File.read(File.expand_path("../data/activity.json", __dir__)))
  last = data["last_commit"] or next :skip
  at = Time.iso8601(last["at"]).getlocal("+09:00")
  where = last["repo"] ? "in #{last["repo"]}" : "in a private repository"
  c.card(round: 22) do
    c.place(circle(7).colored(t.ruby), at: [70, 60], loop: Studio.fade(every: 1.4, to: 0.15))
    ripple = Studio.animate("ripple-now", every: 2.8) { |n| { scale: 1 + n * 2.6, opacity: (1 - n)**1.6 } }
    c.place(ring(radius: 7, thickness: 0.8).colored(t.ruby), at: [70, 60], loop: ripple)
    ticks = Array.new(60) { |i| rect(0.6, (i % 5).zero? ? 7 : 3) }.to_art.in_ring(30, facing_out: true)
    c.place(ticks.colored(t.sub), at: [1120, 60], scale: 1.25)
    hand = rect(0.8, 28).move(up: 14).colored(t.ruby)
    c.place(hand, at: [1120, 60], scale: 1.25, loop: Studio.spin(every: 60))
  end
  c.text("LAST COMMIT", x: 100, y: 66, size: 15, fill: t.sub, weight: 500, font: Studio::MONO, spacing: "0.12em")
  c.text(at.strftime("%b %-d, %H:%M JST"), x: 270, y: 70, size: 32, weight: 800, spacing: "-0.02em")
  c.text(where, x: 560, y: 67, size: 20, fill: t.sub, weight: 500, font: Studio::MONO)
end
