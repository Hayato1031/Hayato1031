# frozen_string_literal: true

# The banner: lace turning inside a dial, around a small red sun.
Studio.piece("hero", 1200, 520, label: "Hayato Nakamura (Myura)") do |c, t|
  centre = [985, 260]
  size = 3.0

  c.card(round: 26) do
    # the dial: 120 even ticks, every tenth one longer, between two hairlines
    ticks = Array.new(120) { |i| rect(0.45, (i % 10).zero? ? 7 : 3) }.to_art.in_ring(113, facing_out: true)
    rims = ring(radius: 120, thickness: 0.3) + ring(radius: 106, thickness: 0.3)
    c.place(ticks.colored(t.sub) + rims.colored(t.faint), at: centre, scale: size,
            loop: Studio.spin(every: 240, clockwise: false))

    # the lace: two fans of hairline ellipses, turning against each other
    far = ellipse(196, 62).outlined(t.ink, width: 0.32).repeat(30).in_fan(over: 180)
    near = ellipse(132, 34).outlined(t.ink, width: 0.32).repeat(21).in_fan(over: 180)
    c.place(far.opacity(t.dark? ? 0.5 : 0.55), at: centre, scale: size, loop: Studio.spin(every: 150))
    c.place(near.opacity(t.dark? ? 0.75 : 0.8), at: centre, scale: size,
            loop: Studio.spin(every: 100, clockwise: false))

    # one red thing: a small sun that sends out a ripple, a moon around it,
    # and three comets that keep to the dial
    ripple = Studio.animate("ripple", every: 5) { |n| { scale: 1 + n * 3.4, opacity: (1 - n)**1.6 } }
    c.place(ring(radius: 5, thickness: 0.35).colored(t.ruby), at: centre, scale: size, loop: ripple)
    c.place(circle(3.3).colored(t.ruby), at: centre, scale: size)
    c.place(circle(1).colored(t.ink).move(up: 12), at: centre, scale: size, loop: Studio.spin(every: 9))
    comet = circle(1.4).colored(t.ruby).orbit(113, every: 30).trail(16, gap: 0.12)
    3.times { |i| c.place(comet.at(0), at: centre, scale: size, turn: i * 120, loop: Studio.spin(every: 30)) }

  end

  c.text("中村 颯 / みゅーら", x: 74, y: 150, size: 22, fill: t.sub, weight: 500, font: Studio::MONO,
                              spacing: "0.06em")
  c.text("Hayato", x: 68, y: 272, size: 112, weight: 800, spacing: "-0.035em")
  c.text("Nakamura", x: 68, y: 378, size: 112, weight: 800, spacing: "-0.035em")
end
