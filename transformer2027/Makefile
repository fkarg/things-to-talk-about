TYPST_FLAGS = --root .. --font-path fonts --ignore-system-fonts

.PHONY: all watch
all: main.pdf main.pdfpc

main.pdf: main.typ theme.typ chapters/*.typ img/* ../references.bib sources.bib
	typst compile $(TYPST_FLAGS) $< $@

# speaker notes for pdfpc
main.pdfpc: main.pdf
	typst eval $(TYPST_FLAGS) --in main.typ 'query(<pdfpc-file>).first().value' > $@

watch:
	typst watch $(TYPST_FLAGS) main.typ
