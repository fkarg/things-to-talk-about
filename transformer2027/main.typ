// Build with `make`.
#import "theme.typ": *

#show: apply-theme.with(
  title: [Attention is All You Need],
  subtitle: [how current language models work, and what limits them],
  author: [Felix Karg],
  date: datetime.today(),
)

#title-slide()

#include "chapters/01-tokens.typ"
#include "chapters/02-transformer.typ"
#include "chapters/03-limits.typ"
#include "chapters/04-models.typ"
#include "chapters/05-long-context.typ"

#include "chapters/06-quantization.typ"
#include "chapters/07-batching.typ"
#include "chapters/08-speculation.typ"
#include "chapters/09-tradeoffs.typ"
#include "chapters/10-efficiency.typ"

#include "chapters/11-training.typ"
#include "chapters/12-systems.typ"
#include "chapters/13-recap.typ"

#include "chapters/14-research.typ"
#include "chapters/15-safety-interp.typ"
#include "chapters/16-limitations.typ"
#include "chapters/17-access.typ"

#focus-slide[What are your questions?]

#show: appendix

== Sources <touying:unoutlined>
#set text(size: 8.5pt)
#columns(2, bibliography("sources.bib", title: none, style: "ieee"))
