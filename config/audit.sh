#!/bin/sh
# Audit ponctuel du setup : à lancer après le clonage avec `make audit`.
# Écrit config/audit.log, ignoré par Git.

ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd) || exit 1
CFG="$ROOT/config/config.mk"
LOG="$ROOT/config/audit.log"

: > "$LOG"
MISS=0
WARN=0
say() { printf '%s\n' "$*" | tee -a "$LOG"; }
ok() { say "[OK]          $*"; }
missing() { say "[MANQUANT]    $*"; MISS=$((MISS + 1)); }
warn() { say "[AVERTISSEMENT] $*"; WARN=$((WARN + 1)); }
get() { sed -n "s/^[[:space:]]*$1[[:space:]]*:=[[:space:]]*//p" "$CFG" | head -n 1; }

YEAR=$(get TEXLIVE_YEAR)
GREG=$(get GREGORIO_VERSION)
OS=$(uname -s)
say "Audit du setup — $(date '+%Y-%m-%d %H:%M:%S')"
say "Système : $OS | TeX configuré : ${YEAR:-?} | Gregorio configuré : ${GREG:-?}"
say ""

# Binaire TeX : override éventuel de config.mk, puis détection Unix/macOS, puis PATH
BIN=""
TBIN=$(get TEXLIVE_BIN)
if [ -n "$TBIN" ] && [ -x "$TBIN/lualatex" ]; then
  BIN=$TBIN
else
  case "$OS" in
    Darwin)
      for d in /usr/local/texlive/"$YEAR"/bin/* /Library/TeX/texbin; do
        [ -x "$d/lualatex" ] && BIN=$d && break
      done
      ;;
    Linux)
      for d in /usr/share/texlive/"$YEAR"/bin/* /usr/local/texlive/"$YEAR"/bin/*; do
        [ -x "$d/lualatex" ] && BIN=$d && break
      done
      ;;
  esac
  if [ -z "$BIN" ]; then
    p=$(command -v lualatex 2>/dev/null) && BIN=$(dirname "$p")
  fi
fi

if [ -n "$BIN" ] && [ -x "$BIN/lualatex" ]; then
  ok "LuaLaTeX installé : $BIN/lualatex"
  if "$BIN/lualatex" --version 2>/dev/null | head -n 1 | grep -q "$YEAR"; then
    ok "Version TeX = $YEAR"
  else
    warn "lualatex n'annonce pas la version $YEAR configurée"
  fi
else
  missing "LuaLaTeX NON installé pour TeX Live $YEAR"
fi

KPS="$BIN/kpsewhich"
[ -x "$KPS" ] || KPS=$(command -v kpsewhich 2>/dev/null)

# Gregorio
if [ -x "$BIN/gregorio" ]; then
  if "$BIN/gregorio" --version 2>/dev/null | grep -q "Gregorio $GREG"; then
    ok "Gregorio $GREG installé"
  else
    missing "Gregorio installé ≠ $GREG"
  fi
else
  missing "Gregorio NON installé pour TeX Live $YEAR"
fi
if [ -n "$KPS" ] && [ -x "$KPS" ]; then
  if "$KPS" gregoriotex.sty >/dev/null 2>&1; then ok "Paquet gregoriotex installé (TeX Live $YEAR)"; else missing "Paquet gregoriotex NON installé (TeX Live $YEAR)"; fi
fi

# Mechtildis : vérifiée seulement si les sources l'utilisent
USES_MECH=$(for f in "$ROOT"/src/*.tex "$ROOT"/textes/*.tex; do
  [ -f "$f" ] || continue
  [ "$f" = "$ROOT/src/mechtildis.tex" ] && continue
  sed 's/%.*//' "$f"
done | grep -c 'mechtildis')
if [ "$USES_MECH" -gt 0 ]; then
  FONT="$ROOT/mechtildis.ttf"
  if [ -f "$FONT" ]; then
    FV=$(strings "$FONT" 2>/dev/null | sed -n 's/.*Version \([0-9][0-9.]*\).*/\1/p' | head -n 1)
    [ -z "$FV" ] && FV=$(fc-scan --format '%{version}' "$FONT" 2>/dev/null | head -n 1)
    if [ -n "$FV" ] && [ "$FV" = "$GREG" ]; then
      ok "Mechtildis $FV = Gregorio $GREG"
    elif [ -z "$FV" ]; then
      warn "Version de mechtildis.ttf illisible : à confirmer ($GREG attendu)"
    else
      missing "Mechtildis $FV ≠ Gregorio $GREG"
    fi
  else
    missing "mechtildis.ttf absent de la racine"
  fi
fi

# Paquets TeX utilisés dans les sources
PKGS=$(sed 's/%.*//' "$ROOT"/src/*.tex "$ROOT"/textes/*.tex 2>/dev/null | tr '\n' ' ' \
  | sed 's/\\/\
\\/g' | sed -n 's/^\\usepackage.*{\([^}]*\)}.*$/\1/p' \
  | tr ',' '\n' | sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//' | grep -v '^$' | sort -u)
if [ -n "$KPS" ] && [ -x "$KPS" ]; then
  for p in $PKGS; do
    if "$KPS" "$p.sty" >/dev/null 2>&1; then ok "Paquet $p installé (TeX Live $YEAR)"; else missing "Paquet $p NON installé (TeX Live $YEAR)"; fi
  done
else
  warn "kpsewhich indisponible : paquets TeX non vérifiés"
fi

# Polices déclarées
FONTS=$(sed 's/%.*//' "$ROOT"/src/*.tex "$ROOT"/textes/*.tex 2>/dev/null | tr '\n' ' ' \
  | grep -oE '\\(setmainfont|setsansfont|setmonofont|fontspec)(\[[^]]*\])?\{[^}]+\}' \
  | sed -e 's/^.*{//' -e 's/}$//')
NFONTS=$(sed 's/%.*//' "$ROOT"/src/*.tex "$ROOT"/textes/*.tex 2>/dev/null | tr '\n' ' ' \
  | grep -oE '\\newfontfamily\\[A-Za-z@]+[[:space:]]*(\[[^]]*\])?[[:space:]]*\{[^}]+\}' \
  | sed -e 's/^.*{//' -e 's/}$//')
FONTS=$(printf '%s\n%s\n' "$FONTS" "$NFONTS" | sort -u)
while IFS= read -r f; do
  [ -z "$f" ] && continue
  local=0
  found=0
  fb=$(printf '%s' "$f" | sed -e 's/\.[tT][tT][fF]$//' -e 's/\.[oO][tT][fF]$//')
  if [ -d "$ROOT/fonts" ] && find "$ROOT/fonts" -maxdepth 2 \( -iname "$fb.otf" -o -iname "$fb.ttf" -o -iname "$f" \) -print 2>/dev/null | grep -q .; then local=1; found=1; fi
  if [ "$found" -eq 0 ]; then
    for d in "$HOME/Library/Fonts" /Library/Fonts /usr/share/fonts /usr/local/share/fonts; do
      if [ -d "$d" ] && find "$d" -maxdepth 5 \( -iname "$fb.otf" -o -iname "$fb.ttf" -o -iname "$f" \) -print 2>/dev/null | grep -q .; then found=1; break; fi
    done
  fi
  if [ "$found" -eq 0 ] && [ -n "$KPS" ] && [ -x "$KPS" ]; then
    fbns=$(printf '%s' "$fb" | tr -d ' ' | tr '[:upper:]' '[:lower:]')
    for cand in "$fb.otf" "$fb.ttf" "$fb-Regular.otf" "$fb-Regular.ttf" "$fbns.otf" "$fbns.ttf" "$fbns-regular.otf" "$fbns-Regular.otf"; do
      if "$KPS" "$cand" >/dev/null 2>&1; then found=1; break; fi
    done
  fi
  if [ "$found" -eq 0 ] && command -v fc-match >/dev/null 2>&1; then
    fc-match "$f" 2>/dev/null | grep -qi "$f" && found=1
  fi
  if [ "$local" -eq 1 ]; then
    ok "Police $f fournie par le projet (fonts/)"
  elif [ "$found" -eq 1 ]; then
    ok "Police $f installée sur la machine"
  else
    missing "Police $f ni fournie par le projet ni installée sur la machine"
  fi
done <<EOF
$FONTS
EOF

# Outils TeX et utilitaires système détectés dans le Makefile et les sources
TEXTOOLS=""
EXT=""
grep -q 'abcm2ps' "$ROOT/Makefile" 2>/dev/null && EXT="$EXT abcm2ps"
grep -q 'ps2eps\|epstopdf' "$ROOT/Makefile" 2>/dev/null && TEXTOOLS="$TEXTOOLS ps2eps epstopdf"
grep -q '\\usepackage{svg}' "$ROOT"/src/*.tex 2>/dev/null && EXT="$EXT inkscape"
for t in $TEXTOOLS; do
  if [ -x "$BIN/$t" ] || command -v "$t" >/dev/null 2>&1; then
    ok "Outil TeX $t installé (TeX Live $YEAR)"
  else
    missing "Outil TeX $t NON installé (TeX Live $YEAR)"
  fi
done
if [ -n "$TEXTOOLS" ]; then
  if command -v gs >/dev/null 2>&1; then ok "Ghostscript installé"; else missing "Ghostscript NON installé"; fi
fi
for t in $EXT; do
  found=0
  key=$(printf '%s' "$t" | tr '[:lower:]' '[:upper:]')_BIN
  o=$(get "$key")
  if [ -n "$o" ] && [ -x "$o/$t" ]; then found=1; fi
  command -v "$t" >/dev/null 2>&1 && found=1
  if [ "$found" -eq 0 ] && [ "$t" = inkscape ] && [ -x /Applications/Inkscape.app/Contents/MacOS/inkscape ]; then found=1; fi
  if [ "$found" -eq 1 ]; then
    ok "Utilitaire système $t installé"
  else
    missing "Utilitaire système $t NON installé"
  fi
done

# Conventions structurelles
[ -f "$ROOT/out/.keep" ] && ok "out/.keep présent" || missing "out/.keep absent"

say ""
say "Résumé : $MISS manquant(s), $WARN avertissement(s). Détails dans config/audit.log."
[ "$MISS" -eq 0 ] || exit 1
