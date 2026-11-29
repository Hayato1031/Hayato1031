# frozen_string_literal: true

require "json"
require "date"

# Square pieces, two to a row, and the punch card.
module More
  DATA = JSON.parse(File.read(File.expand_path("../data/activity.json", __dir__)))
  SIDE = 600

  def self.comma(n) = n.to_s.reverse.scan(/\d{1,3}/).join(",").reverse

  def self.title(c, t, text, x: 56, y: 72)
    c.text(text, x:, y:, size: 15, fill: t.sub, weight: 500, font: Studio::MONO, spacing: "0.12em")
  end
end

# Tree rings: one hairline for every 25 commits, the oldest year in the
# middle, this year outside and red.
Studio.piece("rings", More::SIDE, More::SIDE, label: "My commits by year, drawn as the rings of a tree") do |c, t|
  years = More::DATA.fetch("months").group_by { |month, _| month[0, 4].to_i }.transform_values { |m| m.sum(&:last) }.sort
  centre = [300, 280]
  c.card do
    radius = 16.0
    years.each_with_index do |(_, count), i|
      lines = [(count / 25.0).ceil, 1].max
      newest = i == years.size - 1
      lines.times do |k|
        wobble = 1 + 0.025 * Math.sin(k * 1.7 + i)
        line = ellipse(radius * 2 * wobble, radius * 2 / wobble).outlined(newest ? t.ruby : t.ink, width: 0.7)
        c.place(line.opacity(newest ? 0.9 : 0.55), at: centre, turn: k * 23 + i * 40)
        radius += 3.2
      end
      radius += 9
    end
    c.place(circle(4).colored(t.ruby), at: centre, loop: Studio.pulse(every: 3, to: 1.4))
  end
  More.title(c, t, "COMMITS BY YEAR")
  c.text("one line, 25 commits", x: 544, y: 72, size: 13, fill: t.sub, font: Studio::MONO, anchor: "end")
  years.each_with_index do |(year, count), i|
    x = 56 + i * 104
    c.text(year.to_s, x:, y: 548, size: 13, fill: t.sub, font: Studio::MONO)
    c.text(More.comma(count), x:, y: 528, size: 22, weight: 800, fill: i == years.size - 1 ? t.ruby : t.ink)
  end
end

# The last 365 days round a circle, starting at the top: a dot for each day
# I committed, a speck for each day I did not, and today in red.
Studio.piece("days", More::SIDE, More::SIDE, label: "The last 365 days round a circle, one dot for each day I committed") do |c, t|
  today = Date.parse(More::DATA.fetch("as_of"))
  days = More::DATA.fetch("days")
  list = (0...365).map { |i| days.fetch((today - 364 + i).iso8601, 0) }
  streak = best = 0
  list.each { |n| streak = n.positive? ? streak + 1 : 0; best = [best, streak].max }
  gap = run = 0
  list.each { |n| run = n.zero? ? run + 1 : 0; gap = [gap, run].max }
  active = list.count(&:positive?)
  centre = [300, 312]
  c.card do
    dots = list.each_with_index.map do |n, i|
      if i == 364 then circle(4.5).colored(t.ruby)
      elsif n.positive? then circle(1.6 + 2.6 * Math.sqrt(n / list.max.to_f)).colored(t.ink)
      else circle(0.8).colored(t.faint)
      end
    end
    c.place(dots.to_art.in_ring(206), at: centre, loop: Studio.spin(every: 365))
    c.text(active.to_s, x: centre[0], y: centre[1] + 20, size: 96, weight: 800, anchor: "middle", spacing: "-0.04em")
    c.text("days with a commit", x: centre[0], y: centre[1] + 58, size: 18, fill: t.sub, anchor: "middle", weight: 600)
    c.text("longest run #{best} · longest pause #{gap}", x: centre[0], y: centre[1] + 92, size: 13, fill: t.sub,
                                                       anchor: "middle", font: Studio::MONO)
  end
  More.title(c, t, "THE LAST 365 DAYS")
end

# GitHub's old punch card: a dot for every hour of every weekday, as big
# as the commits made then (Japan time).
Studio.piece("punch", 1200, 400, label: "A punch card of my commits by weekday and hour, Japan time") do |c, t|
  punch = More::DATA.fetch("punch").rotate(1) # Monday first
  peak = punch.flatten.max.to_f
  c.card do
    punch.each_with_index do |row, d|
      row.each_with_index do |n, h|
        x = 150 + h * 41
        y = 112 + d * 38
        dot = n.zero? ? circle(1).colored(t.faint) : circle(2 + 13 * Math.sqrt(n / peak)).colored(n == peak ? t.ruby : t.ink)
        c.place(dot, at: [x, y], loop: n == peak ? Studio.pulse(every: 2, to: 1.25) : nil)
      end
      c.text(%w[MON TUE WED THU FRI SAT SUN][d], x: 74, y: 117 + d * 38, size: 13, fill: t.sub, font: Studio::MONO)
    end
    [0, 6, 12, 18, 23].each do |h|
      c.text(format("%02d", h), x: 150 + h * 41, y: 382, size: 13, fill: t.sub, font: Studio::MONO, anchor: "middle")
    end
  end
  More.title(c, t, "PUNCH CARD · JST", x: 74, y: 64)
end

# Every repository I have started, a square each, a row for each year:
# filled when public, hollow when private.
Studio.piece("started", More::SIDE, More::SIDE, label: "Every repository I have started, one square each, a row for each year") do |c, t|
  started = More::DATA.fetch("started")
  rows = started.group_by { _1["year"] }.sort
  c.card do
    rows.each_with_index do |(year, list), r|
      y = 300 + r * 44
      c.text(year.to_s, x: 56, y: y - 5, size: 13, fill: t.sub, font: Studio::MONO)
      list.sort_by { _1["public"] ? 0 : 1 }.each_with_index do |repo, i|
        x = 120 + (i % 34) * 12.6
        yy = y - 10 + (i / 34) * 12.6
        box = repo["public"] ? square(9.4).colored(r == rows.size - 1 ? t.ruby : t.ink) : square(8.4).outlined(t.sub, width: 1)
        c.place(box, at: [x, yy])
      end
    end
  end
  More.title(c, t, "REPOSITORIES STARTED")
  c.text(started.size.to_s, x: 50, y: 206, size: 120, weight: 800, spacing: "-0.04em")
  open = started.count { _1["public"] }
  c.text("#{open} public, #{started.size - open} private", x: 58, y: 244, size: 18, fill: t.sub, weight: 600)
end

# Every pull request I have opened, as a branch that leaves the main line
# and comes back: an arch from the day it opened. Closed ones are faint.
Studio.piece("pulls", More::SIDE, More::SIDE, label: "Every pull request I have opened, each one an arch over a main line") do |c, t|
  pulls = More::DATA.fetch("pulls")
  first = Date.parse(pulls.first["at"])
  last = Date.parse(More::DATA.fetch("as_of"))
  span = (last - first).to_f
  base = 470
  c.card do
    arcs = pulls.each_with_index.map do |pr, i|
      x = 56 + 488 * (Date.parse(pr["at"]) - first) / span
      x = [x, 520].min
      w = [8 + 40 * ((Math.sin(i * 78.233) * 43_758.5453) % 1), 544 - x].min
      h = w * (1.2 + 1.6 * ((Math.sin(i * 12.9898) * 43_758.5453) % 1))
      merged = pr["state"] == "merged"
      color = i == pulls.size - 1 ? t.ruby : (merged ? t.ink : t.sub)
      %(<path d="M#{x.round(1)} #{base}C#{x.round(1)} #{(base - h).round(1)} #{(x + w).round(1)} #{(base - h).round(1)} #{(x + w).round(1)} #{base}" ) +
        %(fill="none" stroke="#{color}" stroke-width="#{i == pulls.size - 1 ? 1.6 : 0.6}" opacity="#{merged ? 0.55 : 0.3}"#{merged ? "" : ' stroke-dasharray="2 3"'}/>)
    end
    c.raw(arcs.join)
    c.raw(%(<line x1="56" y1="#{base}" x2="556" y2="#{base}" stroke="#{t.ink}" stroke-width="1.4"/>))
    c.place(circle(4).colored(t.ruby), at: [552, base], loop: Studio.fade(every: 1.6, to: 0.2))
    ((first.year + 1)..last.year).each do |year|
      x = 56 + 488 * (Date.new(year, 1, 1) - first) / span
      c.text(year.to_s, x: x.round(1), y: base + 28, size: 13, fill: t.sub, font: Studio::MONO, anchor: "middle")
    end
  end
  More.title(c, t, "PULL REQUESTS")
  merged = pulls.count { _1["state"] == "merged" }
  c.text(merged.to_s, x: 50, y: 196, size: 120, weight: 800, spacing: "-0.04em")
  c.text("merged, of #{pulls.size} opened", x: 58, y: 234, size: 18, fill: t.sub, weight: 600)
end
