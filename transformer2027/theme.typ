// Look of the 2023 Beamer deck (Metropolis, Computer Modern Sans) in Touying.
#import "@preview/touying:0.8.1": *
#import themes.metropolis: *

#let accent = rgb("#eb811b")
#let dark = rgb("#23373b")
#let blue = rgb("#0e52b3")
#let green = rgb("#488145")
#let violet = rgb("#7d3fa0")
#let red = rgb("#c0392b")
#let muted = luma(120)

#let current-act = state("act", "")
#let act(label) = current-act.update(label)

#let chapter-slide(config: (:), level: 1, numbered: true, body) = touying-slide-wrapper(self => {
  let setting(level, numbered, body) = {
    set std.align(horizon)
    show: pad.with(x: 11%, y: 12%)
    set text(size: 1.5em)
    stack(
      dir: ttb,
      spacing: 0.7em,
      context {
        let a = current-act.get()
        if a != "" { text(size: 0.44em, fill: muted, tracking: 0.06em, upper(a)) }
      },
      text(self.colors.neutral-darkest, utils.display-current-heading(
        level: level,
        numbered: numbered,
        style: auto,
      )),
      block(
        height: 2pt,
        width: 100%,
        spacing: 0pt,
        components.progress-bar(
          height: 2pt,
          self.colors.primary,
          self.colors.primary-light,
        ),
      ),
    )
    text(self.colors.neutral-dark, body)
  }
  self = utils.merge-dicts(
    self,
    config-page(fill: self.colors.neutral-lightest),
  )
  touying-slide(
    self: self,
    config: config,
    setting: setting.with(level, numbered),
    body,
  )
})

#let apply-theme(body, ..info) = {
  show: metropolis-theme.with(
    aspect-ratio: "16-9",
    header: self => strong(utils.display-current-heading(depth: self.slide-level)),
    footer: self => context {
      let a = current-act.get()
      let ch = utils.display-current-heading(level: 1, style: h => h.body)
      set text(size: 0.62em, fill: luma(160))
      if a != "" { [#a · #ch] } else { ch }
    },
    footer-right: context text(size: 0.62em, fill: luma(160), utils.slide-counter.display()),
    config-common(
      show-strong-with-alert: false,
      receive-body-for-new-section-slide-fn: true,
      new-section-slide-fn: chapter-slide,
    ),
    config-info(..info),
  )
  set text(font: "Latin Modern Sans", size: 23pt)
  show raw: set text(font: "Latin Modern Mono", size: 1.1em)
  set list(spacing: 0.9em)
  set enum(spacing: 0.9em)
  set table(stroke: none, inset: (x: 0.6em, y: 0.4em))
  show table.cell.where(y: 0): strong
  body
}

// Small grey line for image credits and sources.
#let src(body) = block(above: 0.8em, text(size: 0.6em, fill: muted, body))

// On a chapter's title slide: what we know by now, and the question that comes next.
#let sofar(known, question) = block(above: 1em, text(size: 0.6em)[
  #text(fill: muted)[So far:] #known
  #v(0.25em)
  #text(fill: accent)[*Now:*] *#question*
])

// Why are we looking at this? One line under the title that ties a slide to the ones before.
// `n` is the number of the part on the map slide of chapter 4.
#let lead(body, n: none) = block(below: 0.7em, text(size: 0.74em, {
  if n != none { box(width: 1.2em, height: 0.66em, align(center + horizon, circle(radius: 0.58em, fill: accent, inset: 0pt, align(center + horizon, text(size: 0.8em, fill: white, strong[#n]))))) + h(0.4em) }
  body
}))

// The one sentence a slide should leave behind.
#let key(body) = block(above: 0.8em, text(fill: accent, strong(body)))

// Marks a slide that can be skipped live without breaking what follows.
#let skippable = place(top + right, dy: -0.6em, text(size: 0.7em, fill: accent)[(+)])

// Placeholder for a figure or fact that still has to be made.
#let todo(body) = block(
  width: 100%, inset: 0.8em, stroke: (paint: accent, dash: "dashed"),
  text(size: 0.8em, fill: accent)[TODO: #body],
)

// Labelled box, and boxes joined by arrows.
#let node(body, fill: dark) = box(
  fill: fill.lighten(82%), stroke: 1pt + fill, radius: 3pt, inset: 0.5em, body,
)
#let flow(..steps) = align(center, text(
  size: 0.85em, steps.pos().map(s => if type(s) == str { node(s) } else { s }).join([ #sym.arrow.r ]),
))

// A row of n small squares, one per model layer.
#let layers(n, fill) = range(n).map(_ => box(
  width: 0.62em, height: 1.1em, fill: fill, stroke: 0.5pt + white,
)).join()
#let swatch(fill, label) = [#box(width: 0.7em, height: 0.7em, fill: fill) #label]

// ---- Drawing ----------------------------------------------------------------
// Units are cm. A slide has room for about 26 x 11.
#import "@preview/cetz:0.5.3"
#import cetz.draw

// `s` shrinks the whole drawing, text included.
#let fig(body, s: 100%) = align(center, scale(s, reflow: true, cetz.canvas(length: 1cm, body)))

#let lbl(pos, body, size: 0.7em, fill: dark, anchor: "center") = draw.content(
  pos, text(size: size, fill: fill, body), anchor: anchor,
)

// Box centred on pos.
#let bx(pos, w, h, body, c: dark, solid: false, size: 0.7em, dash: none) = {
  let (x, y) = pos
  draw.rect(
    (x - w / 2, y - h / 2), (x + w / 2, y + h / 2), radius: 0.1,
    fill: if solid { c } else { c.lighten(84%) }, stroke: (paint: c, thickness: 1pt, dash: dash),
  )
  draw.content(pos, box(width: w * 1cm - 0.15cm, align(center, text(
    size: size, fill: if solid { white } else { dark }, body,
  ))))
}

#let arr(..pts, c: dark, w: 1.6pt, dash: none) = draw.line(
  ..pts, stroke: (paint: c, thickness: w, dash: dash), mark: (end: ">", fill: c),
)

// Grid of small squares; color is a function of the index.
#let cells(pos, n, cols, s, color) = for i in range(n) {
  let x = pos.at(0) + calc.rem(i, cols) * s
  let y = pos.at(1) - calc.quo(i, cols) * s
  draw.rect((x, y), (x + s * 0.86, y - s * 0.86), fill: color(i), stroke: none)
}

// Horizontal bars from a shared zero line. rows: (label, value, value label, color)
#let hbars(rows, max, w, h: 0.9, gap: 0.6, size: 0.75em) = {
  for (i, (name, v, shown, c)) in rows.enumerate() {
    let y = -i * (h + gap)
    lbl((-0.3, y), name, anchor: "east", size: size)
    draw.rect((0, y - h / 2), (calc.max(v / max * w, 0.04), y + h / 2), fill: c, stroke: none, radius: (east: 0.12))
    lbl((v / max * w + 0.25, y), strong(shown), anchor: "west", size: size)
  }
  draw.line((0, 0.75), (0, -(rows.len() - 1) * (h + gap) - 0.75), stroke: 1pt + muted)
}

// Map data to canvas coordinates; `log` applies to y or x.
#let scale-fn(range, size, log: false) = {
  let f = if log { v => calc.log(v) } else { v => v }
  let (a, b) = range.map(f)
  v => (f(v) - a) / (b - a) * size
}
#let axes(w, h, xticks, yticks, sx, sy, xlabel: none, ylabel: none) = {
  for (v, shown) in yticks {
    draw.line((0, sy(v)), (w, sy(v)), stroke: 0.5pt + luma(220))
    lbl((-0.2, sy(v)), shown, anchor: "east", size: 0.6em, fill: muted)
  }
  for (v, shown) in xticks { lbl((sx(v), -0.45), shown, size: 0.6em, fill: muted) }
  draw.line((0, 0), (w, 0), stroke: 1pt + muted)
  if xlabel != none { lbl((w / 2, -1.15), xlabel, size: 0.65em) }
  if ylabel != none { lbl((0, h + 0.5), ylabel, size: 0.65em, anchor: "west") }
}
