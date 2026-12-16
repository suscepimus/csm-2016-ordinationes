include config/config.mk

TEXLIVE_BIN ?= $(firstword $(wildcard /usr/local/texlive/$(TEXLIVE_YEAR)/bin/* /usr/share/texlive/$(TEXLIVE_YEAR)/bin/*) $(dir $(shell command -v lualatex 2>/dev/null)))

.PHONY: main sansmarges all clean clean-pdf audit

# Déroulé complet des pièces
main:
	PATH="$(TEXLIVE_BIN):$$PATH" $(TEXLIVE_BIN)/lualatex --output-directory=out --shell-escape src/main.tex

# Partition unitaire sans marges (choisir la pièce dans src/sansmarges.tex)
sansmarges:
	PATH="$(TEXLIVE_BIN):$$PATH" $(TEXLIVE_BIN)/lualatex --output-directory=out --shell-escape src/sansmarges.tex

all: main sansmarges

# Fichiers de travail seulement : les PDF de out/ sont conservés
clean:
	rm -f out/*.aux out/*.gaux out/*.log out/*.out out/*.toc gabc/*.gtex gabc/*.glog

# Rendus seulement
clean-pdf:
	rm -f out/*.pdf

# Audit ponctuel du setup, à lancer après le clonage
audit:
	./config/audit.sh
