# frozen_string_literal: true

# asobi in three lines. Two sets of rings, one going round the other, weave
# a pattern that neither of them has:
#
#   rings = (1..40).map { |i| circle(i * 18).outlined(:white, width: 0.9) }.reduce(:+)
#   moire = rings.opacity(0.4) + rings.orbit(54, every: 30) + circle(5).colored(:crimson).orbit(54, every: 30)
#   show moire, on: :black, paper: [1200, 340]
#
# It is a screen, so it is the same night in both themes.
Studio.piece("asobi", 1200, 340, label: "Moire: one set of white rings circles slowly over another, and curved bands ripple where they cross") do |c, t|
  night = Studio::NIGHT
  rings = (1..40).map { |i| circle(i * 18).outlined(night.ink, width: 0.9) }.reduce(:+)
  orbit = Studio.animate("orbit-54", every: 30, steps: 72) do |n|
    { right: 54 * Math.sin(2 * Math::PI * n), down: -54 * Math.cos(2 * Math::PI * n) }
  end

  c.define(%(<clipPath id="card"><rect width="1200" height="340" rx="22"/></clipPath>))
  c.raw(%(<g clip-path="url(#card)"><rect width="1200" height="340" fill="#{night.paper}"/>))
  c.place(rings.opacity(0.4), at: [600, 170])
  c.place(rings + circle(5).colored(night.ruby), at: [600, 170], loop: orbit)
  c.raw(%(</g><rect x=".5" y=".5" width="1199" height="339" rx="21.5" fill="none" stroke="#{t.dark? ? night.edge : night.paper}"/>))
end
