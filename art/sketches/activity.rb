# frozen_string_literal: true

require "json"
require "date"

# Pictures of what only GitHub knows: when I commit, and how the last year
# sounded. art/fetch.rb counts it all again every week (art/data/activity.json).
module Activity
  DATA = JSON.parse(File.read(File.expand_path("../data/activity.json", __dir__)))

  def self.comma(n) = n.to_s.reverse.scan(/\d{1,3}/).join(",").reverse

  # [[name, share], ...] adding up to 1; the small ones gathered as Other.
  def self.languages(shown = 5)
    sizes = DATA.fetch("languages")
    total = sizes.values.sum.to_f
    top = sizes.first(shown).map { |name, size| [name, size / total] }
    rest = 1 - top.sum { _2 }
    rest > 0.001 ? top + [["Other", rest]] : top
  end

  COLORS = { "Ruby" => :ruby, "TypeScript" => :ink, "JavaScript" => :gold, "HTML" => :iris, "CSS" => :mint }.freeze
  def self.color(t, name) = t.public_send(COLORS.fetch(name, :sub))
end

# A 24-hour clock with midnight at the top. Each hour is a petal as long as
# the commits made in it (Japan time); the busiest hour is red.
Studio.piece("clock", 1200, 560, label: "A 24-hour clock of when my commits land, Japan time") do |c, t|
  hours = Activity::DATA.fetch("hours")
  peak = hours.max.to_f
  busiest = hours.index(hours.max)
  quiet = hours.each_index.select { |h| hours[h].zero? }
  centre = [320, 280]
  size = 1.85

  c.card(round: 26) do
    face = Array.new(96) { |i| rect(0.4, (i % 4).zero? ? 5 : 2) }.to_art.in_ring(110, facing_out: true)
    c.place(face.colored(t.sub) + ring(radius: 117, thickness: 0.3).colored(t.faint), at: centre, scale: size)
    petals = hours.each_with_index.map do |count, hour|
      length = count.zero? ? 0 : 14 + 84 * count / peak
      shape = count.zero? ? circle(0.8).move(up: 14) : petal(length, 6).move(up: 6)
      shape.colored(hour == busiest ? t.ruby : t.ink).opacity(hour == busiest ? 1 : 0.85).rotate(hour * 15)
    end
    c.place(petals.reduce(:+), at: centre, scale: size)
    # a hand that goes round once a minute, as if one minute were a day
    hand = rect(0.35, 104).move(up: 52).colored(t.ruby) + circle(2.2).colored(t.ruby)
    c.place(hand, at: centre, scale: size, loop: Studio.spin(every: 60))
    { 0 => "0", 6 => "6", 12 => "12", 18 => "18" }.each do |hour, label|
      x, y = Asobi::Geometry.polar(126, hour * 15)
      c.text(label, x: Studio.fmt(centre[0] + x * size), y: Studio.fmt(centre[1] + y * size + 5), size: 14,
                    fill: t.sub, anchor: "middle", font: Studio::MONO)
    end
  end

  c.text("WHEN I COMMIT · JST", x: 690, y: 110, size: 15, fill: t.sub, weight: 500, font: Studio::MONO, spacing: "0.12em")
  c.text(format("%02d:00", busiest), x: 684, y: 236, size: 128, weight: 800, spacing: "-0.04em")
  c.text("is my busiest hour.", x: 692, y: 282, size: 26, weight: 700)
  if quiet.any?
    c.text(format("Nothing between %02d:00 and %02d:00.", quiet.first, quiet.last + 1), x: 692, y: 318, size: 20,
                                                                                         fill: t.sub, weight: 500)
  end

  # the week, Monday first
  names = %w[M T W T F S S]
  week = Activity::DATA.fetch("weekdays").rotate(1)
  top = week.max.to_f
  week.each_with_index do |count, i|
    x = 698 + i * 58
    h = 70 * count / top
    c.raw(%(<rect x="#{x}" y="#{Studio.fmt(478 - h)}" width="22" height="#{Studio.fmt(h)}" rx="3" ) +
          %(fill="#{count == top ? t.ruby : t.ink}" opacity="#{count == top ? 1 : 0.85}"/>))
    c.text(names[i], x: x + 11, y: 504, size: 14, fill: t.sub, anchor: "middle", font: Studio::MONO)
  end
end

# The last year as a sound wave: one line a day, as tall as that day's
# commits, mirrored like a waveform. Under it, the languages in one bar.
Studio.piece("year", 1200, 440, label: "The last year of commits drawn as a sound wave, and the share of each language") do |c, t|
  today = Date.parse(Activity::DATA.fetch("as_of"))
  days = Activity::DATA.fetch("days")
  list = (0...365).map { |i| days.fetch((today - 364 + i).iso8601, 0) }
  peak = list.max.to_f
  total = list.sum

  c.card(round: 26) do
    left = 74
    width = 1052
    mid = 196
    step = width / 365.0
    c.raw(%(<line x1="#{left}" y1="#{mid}" x2="#{left + width}" y2="#{mid}" stroke="#{t.faint}" stroke-width="1"/>))
    list.each_with_index do |count, i|
      next if count.zero?

      h = 6 + 92 * Math.sqrt(count / peak)
      line = rect([step * 0.7, 1.2].max, h * 2).colored(count == peak ? t.ruby : t.ink)
      c.place(line, at: [left + step * (i + 0.5), mid], loop: Studio.pulse(every: 3.2, to: 1.12),
                    into: i * 0.03, opacity: count == peak ? 1 : 0.8)
    end
    # today, at the right edge
    c.place(circle(4).colored(t.ruby), at: [left + width - 2, mid], loop: Studio.fade(every: 1.6, to: 0.2))

    # languages, one bar
    y = 344
    x = left.to_f
    Activity.languages.each_with_index do |(name, share), i|
      w = width * share
      c.raw(%(<rect x="#{Studio.fmt(x)}" y="#{y}" width="#{Studio.fmt([w - 3, 1].max)}" height="8" rx="4" fill="#{Activity.color(t, name)}"/>))
      if w > 70
        c.text(%(#{name} <tspan fill="#{t.sub}" font-family='#{Studio::MONO}'>#{(share * 100).round}%</tspan>),
               x: Studio.fmt(x), y: y + 36, size: 16, weight: 600)
      end
      x += w
    end
  end

  c.text("A YEAR OF COMMITS, DAY BY DAY", x: 74, y: 70, size: 15, fill: t.sub, weight: 500, font: Studio::MONO, spacing: "0.12em")
  c.text("#{Activity.comma(total)} commits", x: 1126, y: 70, size: 15, fill: t.sub, weight: 500, font: Studio::MONO,
                                               spacing: "0.12em", anchor: "end")
  c.text("LANGUAGES", x: 74, y: 326, size: 13, fill: t.sub, weight: 500, font: Studio::MONO, spacing: "0.12em")
end
