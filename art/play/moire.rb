require "asobi"

# Moire: one set of rings goes round another, and where they cross they
# weave a pattern that neither of them has.
rings = (1..40).map { |i| circle(i * 18).outlined(:white, width: 0.9) }.reduce(:+)
moving = (rings + circle(5).colored(:crimson)).orbit(54, every: 30)

show rings.opacity(0.4) + moving, on: "#0b0b0f", paper: [1200, 340]
