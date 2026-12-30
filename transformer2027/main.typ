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
#include "chapters/05-inference.typ"
#include "chapters/06-systems.typ"
#include "chapters/07-training.typ"
#include "chapters/08-efficiency.typ"
#include "chapters/09-limitations.typ"
#include "chapters/10-research.typ"
#include "chapters/11-access.typ"
#include "chapters/12-recap.typ"

#show: appendix

== Sources <touying:unoutlined>
#set text(size: 8.5pt)
#columns(2, bibliography("../references.bib", title: none, style: "ieee"))
