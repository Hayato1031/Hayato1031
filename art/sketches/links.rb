# frozen_string_literal: true

# The buttons under the banner, and the rule at the foot of the page.
module Links
  HEIGHT = 44
  ADVANCE = 9.9 # one letter of the label: 15px monospace with its spacing
  LABELS = { "asobi" => "asobi", "portfolio" => "Portfolio", "qiita" => "Qiita", "x" => "X",
             "wantedly" => "Wantedly", "playground" => "Try it in your browser",
             "source" => "Source", "seed" => "Plant a seed" }.freeze
  LOUD = %w[asobi playground seed].freeze # the red ones
end

Links::LABELS.each do |name, label|
  letters = label.upcase
  length = (letters.size * Links::ADVANCE).round
  width = length + 46
  Studio.piece("link-#{name}", width, Links::HEIGHT, label:) do |c, t|
    loud = Links::LOUD.include?(name)
    c.raw(%(<rect x=".75" y=".75" width="#{width - 1.5}" height="#{Links::HEIGHT - 1.5}" rx="21.25" ) +
          %(fill="#{loud ? t.ruby : "none"}" stroke="#{loud ? t.ruby : t.sub}" stroke-width="1.5"/>))
    c.text(letters, x: 23, y: 27.5, size: 15, fill: loud ? "#ffffff" : t.ink, weight: 600, font: Studio::MONO,
                    length: length - 1.5)
  end
end

# A ruler: the dial of the banner, laid out flat, with one red mark sliding
# along it.
Studio.piece("rule", 1200, 56, label: "A ruler of fine ticks with one red mark sliding along it") do |c, t|
  ticks = Array.new(121) { |i| rect(1, (i % 10).zero? ? 22 : (i % 5).zero? ? 14 : 8) }.to_art.in_row(gap: 8.6)
  c.place(ticks.colored(t.sub).opacity(0.7), at: [600, 28])
  glide = Studio.animate("glide", every: 18, steps: 2) { |n| { right: 1152 * (n < 0.5 ? n * 2 : 2 - n * 2) } }
  c.place(circle(4).colored(t.ruby), at: [24, 28], loop: glide)
end
