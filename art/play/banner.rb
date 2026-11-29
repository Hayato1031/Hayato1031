require "asobi"

# The banner of github.com/Hayato1031 as a live sketch: lace turning inside
# a dial, one small red sun, a moon, a comet. Change a number and watch.
ticks = Array.new(60) { |i| rect(0.5, (i % 5).zero? ? 7 : 3) }.to_art.in_ring(113, facing_out: true)
dial = ticks.colored(:gray).spin(every: 16, clockwise: false)

far = ellipse(196, 62).outlined(:white, width: 0.32).repeat(30).in_fan(over: 180)
near = ellipse(132, 34).outlined(:white, width: 0.32).repeat(21).in_fan(over: 180)
lace = far.opacity(0.5).spin(every: 16) + near.opacity(0.75).spin(every: 8, clockwise: false)

sun = circle(3.3).colored(:crimson).pulse(every: 4, to: 1.3)
moon = circle(1).colored(:white).orbit(12, every: 8)
comet = circle(1.4).colored(:crimson).orbit(113, every: 16).trail(12, gap: 0.12)

show dial + lace + sun + moon + comet, on: "#0b0b0f"
