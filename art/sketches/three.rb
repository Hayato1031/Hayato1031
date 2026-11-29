# frozen_string_literal: true

require "json"
require "date"

module Three
  DATA = JSON.parse(File.read(File.expand_path("../data/activity.json", __dir__)))
  SEEDS = JSON.parse(File.read(File.expand_path("../data/seeds.json", __dir__))).fetch("seeds")

  def self.comma(n) = n.to_s.reverse.scan(/\d{1,3}/).join(",").reverse
  def self.title(c, t, text, x:, y:, anchor: "start")
    c.text(text, x:, y:, size: 15, fill: t.sub, weight: 500, font: Studio::MONO, spacing: "0.12em", anchor:)
  end
  # The same random-looking number for the same i, every time.
  def self.noise(i) = (Math.sin(i * 12.9898 + 78.233) * 43_758.5453) % 1
end

# The tide: lines I added each week rise above the line, lines I deleted
# sink below it in red. Heights are on a log scale, so a week of one
# hundred thousand lines does not drown the quiet ones.
Studio.piece("tide", 1200, 420, label: "Lines I added and deleted each week, as a tide rising and falling") do |c, t|
  today = Date.parse(Three::DATA.fetch("as_of"))
  tide = Three::DATA.fetch("tide")
  weeks = 104
  start = today - today.wday - (weeks - 1) * 7
  list = (0...weeks).map { |i| tide.fetch((start + i * 7).iso8601, [0, 0]) }
  height = ->(n) { n.zero? ? 0 : 14 * Math.log10(1 + n) }
  left = 74
  width = 1052
  mid = 236
  step = width / (weeks - 1).to_f
  shape = lambda do |sign, index|
    points = list.each_with_index.map { |w, i| [left + i * step, mid - sign * height.(w[index])] }
    d = +"M#{left} #{mid}"
    points.each_cons(2) do |(x1, y1), (x2, y2)|
      cx = (x1 + x2) / 2
      d << "C#{cx.round(1)} #{y1.round(1)} #{cx.round(1)} #{y2.round(1)} #{x2.round(1)} #{y2.round(1)}"
    end
    d << "L#{left + width} #{mid}Z"
  end
  added = list.sum(&:first)
  deleted = list.sum(&:last)

  c.card(round: 26) do
    c.raw(%(<path d="#{shape.(1, 0)}" fill="#{t.ink}" fill-opacity="0.1" stroke="#{t.ink}" stroke-width="1.2"/>))
    c.raw(%(<path d="#{shape.(-1, 1)}" fill="#{t.ruby}" fill-opacity="0.75" stroke="#{t.ruby}" stroke-width="1.2"/>))
    c.raw(%(<line x1="#{left}" y1="#{mid}" x2="#{left + width}" y2="#{mid}" stroke="#{t.sub}" stroke-width="1"/>))
    # this week, blinking at the right end of the line
    c.place(circle(4).colored(t.ruby), at: [left + width, mid], loop: Studio.fade(every: 1.6, to: 0.2))
    (start.year + 1..today.year).each do |year|
      x = left + width * (Date.new(year, 1, 1) - start) / (today - start).to_f
      c.text(year.to_s, x: x.round(1), y: 386, size: 13, fill: t.sub, font: Studio::MONO, anchor: "middle")
    end
  end
  Three.title(c, t, "THE TIDE · TWO YEARS, WEEK BY WEEK", x: 74, y: 70)
  c.text(%(+#{Three.comma(added)} <tspan fill="#{t.ruby}">−#{Three.comma(deleted)}</tspan>), x: 1126, y: 72, size: 22,
         weight: 800, anchor: "end")
  c.text("lines, log scale", x: 1126, y: 96, size: 13, fill: t.sub, font: Studio::MONO, anchor: "end")
end

# The last year as a city: a tower for every day, as tall as its commits,
# one street for each week. The busiest day is red.
Studio.piece("city", 1200, 600, label: "The last year of commits as a city, one tower for every day") do |c, t|
  today = Date.parse(Three::DATA.fetch("as_of"))
  days = Three::DATA.fetch("days")
  start = today - today.wday - 51 * 7 # a Sunday, 52 weeks ago
  cells = []
  (0...52).each { |w| (0..6).each { |d| day = start + w * 7 + d; cells << [w, d, day <= today ? days.fetch(day.iso8601, 0) : nil] } }
  peak = cells.map(&:last).compact.max.to_f
  ox = 150
  oy = 228
  week = [17.2, 5.6]
  side = [-11, 7.2]
  at = ->(w, d) { [ox + w * week[0] + d * side[0], oy + w * week[1] + d * side[1]] }
  quad = ->(pts) { pts.map { |x, y| "#{x.round(1)},#{y.round(1)}" }.join(" ") }

  c.card(round: 26) do
    cells.reject { _3.nil? }.sort_by { |w, d, _| w * week[1] + d * side[1] }.each do |w, d, n|
      a = at.(w, d)
      b = at.(w + 0.82, d)
      cc = at.(w + 0.82, d + 0.82)
      dd = at.(w, d + 0.82)
      h = n.zero? ? 0 : 6 + 120 * Math.sqrt(n / peak)
      up = ->(p) { [p[0], p[1] - h] }
      red = n == peak
      line = red ? t.ruby : t.ink
      if h.zero?
        c.raw(%(<polygon points="#{quad.([a, b, cc, dd])}" fill="none" stroke="#{t.faint}" stroke-width="0.8"/>))
        next
      end
      c.raw(%(<polygon points="#{quad.([dd, cc, up.(cc), up.(dd)])}" fill="#{red ? t.ruby : t.paper}" stroke="#{line}" stroke-width="0.8"/>))
      c.raw(%(<polygon points="#{quad.([b, cc, up.(cc), up.(b)])}" fill="#{red ? t.ruby : t.paper}" stroke="#{line}" stroke-width="0.8"/>))
      c.raw(%(<polygon points="#{quad.([dd, cc, up.(cc), up.(dd)])}" fill="#{line}" opacity="0.18"/>))
      c.raw(%(<polygon points="#{quad.([up.(a), up.(b), up.(cc), up.(dd)])}" fill="#{red ? t.ruby : t.paper}" stroke="#{line}" stroke-width="0.8"/>))
    end
    tw = (today - start).to_i
    x, y = at.(tw / 7 + 0.41, tw % 7 + 0.41)
    c.place(circle(4).colored(t.ruby), at: [x, y - 2], loop: Studio.fade(every: 1.6, to: 0.2))
  end
  Three.title(c, t, "A YEAR OF COMMITS AS A CITY", x: 74, y: 70)
  c.text("one tower a day · one street a week", x: 74, y: 96, size: 13, fill: t.sub, font: Studio::MONO)
  c.text("today", x: 1126, y: 70, size: 13, fill: t.ruby, font: Studio::MONO, anchor: "end")
end

# Seeds from visitors: everyone who opens an issue titled "seed" on this
# repository adds a petal, on the golden angle like a sunflower.
Studio.piece("seeds", 1200, 460, label: "A flower with one petal for every visitor who planted a seed") do |c, t|
  seeds = Three::SEEDS
  centre = [880, 230]
  c.card(round: 26) do
    ring_ticks = Array.new(120) { |i| rect(0.4, (i % 10).zero? ? 6 : 2.5) }.to_art.in_ring(190, facing_out: true)
    c.place(ring_ticks.colored(t.faint), at: centre, loop: Studio.spin(every: 240))
    petals = seeds.each_with_index.map do |_, i|
      length = 40 + 120 * Math.sqrt((i + 1) / [seeds.size, 1].max.to_f)
      newest = i == seeds.size - 1
      petal(length, 10 + 8 * Three.noise(i)).outlined(newest ? t.ruby : t.ink, width: newest ? 1.6 : 0.8)
                                           .rotate(i * 137.508)
    end
    # room for the next ones: faint dashed petals where seeds will go
    room = Array.new(21) { |i| petal(150, 16).rotate(i * 137.508) }.drop(seeds.size)
    room.each do |ghost|
      c.raw(%(<g transform="translate(#{centre[0]} #{centre[1]})" stroke-dasharray="2 4">#{ghost.outlined(t.sub, width: 0.8).opacity(0.45).svg}</g>))
    end
    c.place(petals.reduce(:+), at: centre, loop: Studio.sway(every: 8, by: 3)) unless petals.empty?
    c.place(circle(7).colored(t.ruby), at: centre, loop: Studio.pulse(every: 2.4, to: 1.3))
  end
  Three.title(c, t, "SEEDS FROM VISITORS", x: 74, y: 104)
  c.text(seeds.size.to_s, x: 66, y: 250, size: 150, weight: 800, spacing: "-0.04em")
  if seeds.empty?
    c.text("No seeds yet. Plant the first one:", x: 76, y: 300, size: 22, weight: 700)
  else
    c.text("planted so far. The newest", x: 76, y: 300, size: 22, weight: 700)
    c.text(%(came from <tspan fill="#{t.ruby}">@#{Asobi.escape(seeds.last["login"])}</tspan>.), x: 76, y: 332, size: 22, weight: 700)
  end
  c.text("open an issue titled “seed”", x: 76, y: 380, size: 17, fill: t.sub, font: Studio::MONO)
end
