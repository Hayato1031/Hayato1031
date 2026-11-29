# frozen_string_literal: true

ENV["ASOBI_LIVE"] = "0" # asobi only draws here; no browser opens
require "asobi"

# asobi draws every picture on this profile. Studio only does what an image
# on GitHub needs: it places the pictures on a canvas and loops them with
# CSS, so each piece is one self-contained SVG with no script inside.
#
# The loops are asobi's own motion words, written as CSS: spin turns at a
# steady speed, and pulse and fade swell on asobi's cosine curve.
module Studio
  SANS = %(-apple-system, BlinkMacSystemFont, "Segoe UI", "Hiragino Sans", "Yu Gothic UI", ) +
         %("Noto Sans JP", "Noto Sans CJK JP", Meiryo, sans-serif)
  MONO = %(ui-monospace, SFMono-Regular, "SF Mono", Menlo, Consolas, "Liberation Mono", monospace)

  # Two papers: night for GitHub's dark themes, day for its light ones.
  # Ink, paper and one red. The other colours are kept for data.
  Theme = Data.define(:name, :paper, :edge, :ink, :sub, :faint, :ruby, :gold, :iris, :mint) do
    def dark? = name == "dark"
  end

  NIGHT = Theme.new(name: "dark", paper: "#0b0b0f", edge: "#26262e", ink: "#f4f2ec", sub: "#9896a1",
                    faint: "#2c2c36", ruby: "#ff4d6d", gold: "#f2b84b", iris: "#7f8ffa", mint: "#45d6b5")
  DAY = Theme.new(name: "light", paper: "#f7f5ef", edge: "#e2ddd1", ink: "#15151a", sub: "#6c6a76",
                  faint: "#d9d4c8", ruby: "#e11d48", gold: "#c98a12", iris: "#4f5fd6", mint: "#0d9a86")
  THEMES = [NIGHT, DAY].freeze

  # One way of looping: the CSS keyframes, and how one pass is timed.
  Loop = Data.define(:name, :frames, :seconds, :easing, :back_and_forth, :every)

  SWELL = "cubic-bezier(.37,0,.63,1)" # asobi's swell: (1 - cos) / 2

  module_function

  # Round and round, once every +every+ seconds.
  def spin(every: 4, clockwise: true)
    turn = clockwise ? 360 : -360
    Loop.new("spin#{clockwise ? "" : "-back"}", "to{transform:rotate(#{turn}deg)}", every, "linear", false, every)
  end

  # Grow to +to+ times the size and back.
  def pulse(every: 1, to: 1.2)
    Loop.new("pulse-#{slug(to)}", "to{transform:scale(#{to})}", every / 2.0, SWELL, true, every)
  end

  # Fade to +to+ and back.
  def fade(every: 2, to: 0.2)
    Loop.new("fade-#{slug(to)}", "to{opacity:#{to}}", every / 2.0, SWELL, true, every)
  end

  # Rock +by+ degrees one way, then the other.
  def sway(every: 2, by: 10)
    Loop.new("sway-#{slug(by)}", "from{transform:rotate(#{-by}deg)}to{transform:rotate(#{by}deg)}",
             every / 2.0, SWELL, true, every)
  end

  # Go there and come back.
  def drift(right: 0, down: 0, every: 4)
    Loop.new("drift-#{slug(right)}-#{slug(down)}", "to{transform:translate(#{right}px,#{down}px)}",
             every / 2.0, SWELL, true, every)
  end

  # Your own loop, like asobi's animate: the block gets t, from 0 up to 1,
  # and answers what changes then (scale:, turn:, right:, down:, opacity:,
  # and wide:/tall: to stretch one way). It is written out as +steps+
  # keyframes with straight lines between them.
  def animate(name, every: 4, steps: 24)
    frames = (0..steps).map do |i|
      now = yield(i / steps.to_f)
      moves = []
      moves << "translate(#{fmt(now[:right] || 0)}px,#{fmt(now[:down] || 0)}px)" if now[:right] || now[:down]
      moves << "rotate(#{fmt(now[:turn])}deg)" if now[:turn]
      wide = (now[:scale] || 1) * (now[:wide] || 1)
      tall = (now[:scale] || 1) * (now[:tall] || 1)
      moves << "scale(#{fmt(wide)},#{fmt(tall)})" if now[:scale] || now[:wide] || now[:tall]
      rule = +""
      rule << "transform:#{moves.join(" ")};" unless moves.empty?
      rule << "opacity:#{fmt(now[:opacity])};" if now[:opacity]
      "#{fmt(100.0 * i / steps)}%{#{rule.chomp(";")}}"
    end
    Loop.new(name, frames.join, every, "linear", false, every)
  end

  def slug(number) = number.to_s.tr(".-", "pm")

  def fmt(number) = Asobi.fmt(number)

  # A canvas of +width+ by +height+ in one theme.
  class Canvas
    attr_reader :width, :height, :theme

    def initialize(width, height, theme, label:)
      @width = width
      @height = height
      @theme = theme
      @label = label
      @body = +""
      @defs = +""
      @loops = {}
    end

    # SVG that is not a picture: the card, the letters.
    def raw(svg)
      @body << svg
      self
    end

    def define(svg)
      @defs << svg
      self
    end

    # A picture with its centre at +at+, drawn +scale+ times as big.
    # +loop+ is one loop or several (the first is the outermost).
    # +into+ starts the loop that many seconds in.
    def place(art, at: [width / 2.0, height / 2.0], scale: 1, turn: 0, loop: nil, into: 0, opacity: nil)
      inner = looped(Asobi.art(art).svg, Array(loop), into)
      inner = %(<g opacity="#{Studio.fmt(opacity)}">#{inner}</g>) if opacity
      @body << %(<g transform="#{transform(at, scale, turn)}">#{inner}</g>)
      self
    end

    # Each picture of a group loops by itself, around its own centre, and
    # starts a little after the one before: asobi's one_by_one.
    # +gap+ is the seconds between neighbours (the loop shared out evenly
    # when left out).
    def one_by_one(group, loop:, at: [width / 2.0, height / 2.0], scale: 1, turn: 0, gap: nil)
      many = Asobi::Many.of(Asobi.art(group))
      # a colour given to the whole group goes along with each picture
      items = many.map { |item| many.style.empty? ? item : Asobi::Many.new(items: [item], style: many.style) }
      gap ||= loop.every / items.size.to_f
      inside = items.each_with_index.map do |item, i|
        box = item.bounds
        cx = Studio.fmt(box.cx)
        cy = Studio.fmt(box.cy)
        moved = %(<g transform="translate(#{Studio.fmt(-box.cx)} #{Studio.fmt(-box.cy)})">#{item.svg}</g>)
        %(<g transform="translate(#{cx} #{cy})">#{looped(moved, [loop], -(i * gap))}</g>)
      end
      @body << %(<g transform="#{transform(at, scale, turn)}">#{inside.join}</g>)
      self
    end

    # The paper everything sits on: a rounded card with a hairline edge.
    # What the block draws is cut off at the card's corners.
    def card(round: 22)
      define(%(<clipPath id="card"><rect width="#{width}" height="#{height}" rx="#{round}"/></clipPath>))
      raw(%(<g clip-path="url(#card)"><rect width="#{width}" height="#{height}" fill="#{theme.paper}"/>))
      yield
      raw(%(</g><rect x=".5" y=".5" width="#{width - 1}" height="#{height - 1}" rx="#{round - 0.5}" ) +
          %(fill="none" stroke="#{theme.edge}"/>))
    end

    # What the block draws shows only through +shape+ (asobi's clipped_by,
    # with the window standing still while the pictures behind it move).
    def window(shape, at: [width / 2.0, height / 2.0], scale: 1)
      @windows = (@windows || 0) + 1
      define(%(<mask id="window#{@windows}" maskUnits="userSpaceOnUse" x="0" y="0" width="#{width}" ) +
             %(height="#{height}" style="mask-type:alpha"><g transform="#{transform(at, scale, 0)}">) +
             %(#{Asobi.art(shape).svg}</g></mask>))
      raw(%(<g mask="url(#window#{@windows})">))
      yield
      raw("</g>")
    end

    def text(string, x:, y:, size:, fill: theme.ink, weight: 400, anchor: "start", font: SANS, spacing: nil,
             length: nil, opacity: nil)
      extra = +""
      extra << %( letter-spacing="#{spacing}") if spacing
      extra << %( textLength="#{length}" lengthAdjust="spacingAndGlyphs") if length
      extra << %( opacity="#{opacity}") if opacity
      @body << %(<text x="#{x}" y="#{y}" font-family='#{font}' font-size="#{size}" font-weight="#{weight}" ) +
               %(fill="#{fill}" text-anchor="#{anchor}"#{extra}>#{string}</text>)
      self
    end

    def to_svg
      %(<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 #{width} #{height}" width="#{width}" ) +
        %(height="#{height}" role="img" aria-label="#{Asobi.escape(@label)}" ) +
        %(stroke-linejoin="round" stroke-linecap="round">) +
        %(<title>#{Asobi.escape(@label)}</title>#{style}#{@defs.empty? ? "" : "<defs>#{@defs}</defs>"}#{@body}</svg>\n)
    end

    private

    def transform(at, scale, turn)
      parts = ["translate(#{Studio.fmt(at[0])} #{Studio.fmt(at[1])})"]
      parts << "rotate(#{Studio.fmt(turn)})" unless turn.zero?
      parts << "scale(#{Studio.fmt(scale)})" unless scale == 1
      parts.join(" ")
    end

    # +svg+ wrapped in one group for each loop, +into+ seconds into it.
    def looped(svg, loops, into)
      loops.reverse.reduce(svg) do |inside, loop|
        @loops[klass(loop)] = loop
        # a negative delay starts a loop partway in, so nothing waits to begin
        ahead = into % loop.every
        start = ahead.zero? ? "" : %( style="animation-delay:#{Studio.fmt(-ahead)}s")
        %(<g class="#{klass(loop)}"#{start}>#{inside}</g>)
      end
    end

    def klass(loop) = "#{loop.name}-#{Studio.slug(Studio.fmt(loop.seconds))}"

    # Loops stop for people who ask their system for less motion.
    def style
      return "" if @loops.empty?

      frames = @loops.values.map { |loop| "@keyframes #{loop.name}{#{loop.frames}}" }.uniq
      rules = @loops.map do |name, loop|
        way = loop.back_and_forth ? " alternate" : ""
        ".#{name}{animation:#{loop.name} #{Studio.fmt(loop.seconds)}s #{loop.easing} infinite#{way}}"
      end
      "<style>g{transform-origin:0 0}#{frames.join}#{rules.join}" \
        "@media (prefers-reduced-motion:reduce){g{animation:none!important}}</style>"
    end
  end
end

# The pieces of this profile, and writing them out.
module Studio
  Piece = Data.define(:name, :width, :height, :label, :draw)
  PIECES = []

  module_function

  # A piece is drawn once for each theme:
  #   Studio.piece("hero", 1200, 520, label: "...") { |canvas, theme| ... }
  def piece(name, width, height, label:, &draw)
    PIECES << Piece.new(name, width, height, label, draw)
  end

  # Writes every piece into +folder+ as NAME-dark.svg and NAME-light.svg.
  def build(folder, only: nil)
    PIECES.each do |piece|
      next if only && !only.include?(piece.name)

      THEMES.each do |theme|
        canvas = Canvas.new(piece.width, piece.height, theme, label: piece.label)
        next if piece.draw.call(canvas, theme) == :skip
        path = File.join(folder, "#{piece.name}-#{theme.name}.svg")
        File.write(path, canvas.to_svg)
        puts format("%-28s %6.1f KB", File.basename(path), File.size(path) / 1000.0)
      end
    end
  end
end
