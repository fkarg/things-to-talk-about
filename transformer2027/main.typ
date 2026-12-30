// Build with `make` (needs ../references.bib, see ../export_zotero.py).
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
#include "chapters/10-systems.typ"
#include "chapters/11-training.typ"
#include "chapters/12-efficiency.typ"
#include "chapters/13-research.typ"
#include "chapters/14-limitations.typ"
#include "chapters/15-access.typ"
#include "chapters/16-recap.typ"

#show: appendix

== Sources <touying:unoutlined>
#set text(size: 8.5pt)
// IEEE style drops the date of @misc entries, which is what Zotero makes of arXiv papers.
#let zotero = bytes(read("../references.bib").replace("@misc{", "@report{"))
#columns(2, bibliography((zotero, "sources.bib"), title: none, style: "ieee"))
