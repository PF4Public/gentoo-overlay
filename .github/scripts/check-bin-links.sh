#!/usr/bin/env bash
# DT_NEEDED vs RDEPEND cross-check for the merged -bin packages.
#
# The -bin workflows merge with emerge --nodeps: dependencies are neither
# resolved nor installed, so a RDEPEND gap is invisible in CI and only
# surfaces in a user's dynamic loader (the libminizip / libgbm incidents).
# This script closes that gap at declaration level: it collects the
# binaries' DT_NEEDED SONAMEs, subtracts the glibc base set and the
# SONAMEs bundled inside the package image itself, and resolves every
# remainder against the ebuilds' RDEPEND through bin-link-map.txt
# (SONAME base -> provider atom(s), any-of, optional trailing use=FLAG).
# Map keys are the SONAME base name - everything before ".so" - so a
# version-suffix bump within a known family (libFLAC.so.14 -> libFLAC.so.15,
# subslot changes) does not false-positive; only a genuinely new library
# family fires UNMAPPED and forces the review.
#
# Env (set by the workflow step, expanded inside the container):
#   EBUILDS    repo-relative ebuild paths (whitespace-separated)
#   BINS       absolute binary paths inside the container (globs expand)
#   SCAN_DIRS  absolute dirs whose ELF SONAMEs count as bundled (globs ok)
#   WS         workspace root inside the container (default /workspace)
#
# Exit: 0 all resolved; 1 missing/unmapped providers; 2 infrastructure.
set -uo pipefail

WS="${WS:-/workspace}"
MAP="$WS/.github/scripts/bin-link-map.txt"

: "${EBUILDS:?EBUILDS not set}" "${BINS:?BINS not set}" "${SCAN_DIRS:?SCAN_DIRS not set}"
[[ -f "$MAP" ]] || { echo "map file missing: $MAP" >&2; exit 2; }

# glibc/base set - never a RDEPEND concern for these packages (single line:
# the case-match below needs space separation, no newlines)
BASE=" ld-linux-x86-64.so.2 libc.so.6 libm.so.6 libgcc_s.so.1 libpthread.so.0 libdl.so.2 librt.so.1 libanl.so.1 libresolv.so.2 libnsl.so.1 libutil.so.1 libcrypt.so.1 libstdc++.so.6 "

needed=""
for b in $BINS; do
  [[ -f "$b" ]] || { echo "binary not found in image: $b" >&2; exit 2; }
  needed+="$(readelf -d "$b" 2>/dev/null | sed -n 's/.*(NEEDED).*\[\(.*\)\]/\1/p')"$'\n'
done
needed=$(printf '%s' "$needed" | sort -u)

bundled=$(
  find $SCAN_DIRS -type f 2>/dev/null | while read -r f; do
    readelf -d "$f" 2>/dev/null | sed -n 's/.*(SONAME).*\[\(.*\)\]/\1/p'
  done | sort -u | tr '\n' ' '
)

rdepend=$(for e in $EBUILDS; do
    [[ -f "$WS/$e" ]] || { echo "ebuild not found: $WS/$e" >&2; exit 2; }
    awk '
      /^RDEPEND="/ {
        inb=1
        sub(/^RDEPEND="/, "")
        if (index($0, "\"") > 0) { sub(/".*$/, ""); print; inb=0; next }
        print; next
      }
      inb {
        if (index($0, "\"") > 0) { sub(/".*$/, ""); inb=0 }
        print
      }' "$WS/$e"
  done)
[[ -n "$rdepend" ]] || { echo "no RDEPEND parsed from: $EBUILDS" >&2; exit 2; }

# does the RDEPEND text declare atom cat/pkg (optionally with USE flag)?
# Tokens are matched after stripping version/slot/use decorations; a match
# requires the remainder of the token to be empty or start with : [ -digit _
# (so libwebp never matches libwebp-decoder, gtk+ matches gtk+:3[X]).
rdepend_has() {
  awk -v dep="$1" -v use="$2" '
    {
      line=$0
      sub(/#.*/, "", line)
      n=split(line, toks, /[[:space:]]+/)
      for (i=1; i<=n; i++) {
        orig=toks[i]
        t=orig
        sub(/^[<>=!~]+/, "", t)
        if (index(t, dep) != 1) continue
        tail=substr(t, length(dep)+1)
        if (!(tail == "" || tail ~ /^:/ || tail ~ /^\[/ || tail ~ /^-[0-9]/ || tail ~ /^_/)) continue
        if (use == "") { found=1; continue }
        if (match(orig, /\[[^]]*\]/)) {
          inner=substr(orig, RSTART+1, RLENGTH-2)
          gsub(/[?+]/, "", inner)
          gsub(/\([^)]*\)/, "", inner)
          m=split(inner, p, /[,[:space:]]+/)
          for (j=1; j<=m; j++) if (p[j] == use) { found=1; break }
        }
      }
    }
    END { exit (found ? 0 : 1) }' <<< "$3"
}

fails=0; unmapped=0; checked=0
for soname in $needed; do
  case "$BASE" in *" $soname "*) continue ;; esac
  case " $bundled " in *" $soname "*) continue ;; esac
  checked=$((checked+1))
  # map key = SONAME base (before ".so"); exact field match, no regex
  # metacharacter hazards (lib names contain dots and dashes)
  base=${soname%.so*}
  line=$(awk -v b="$base" '$1 == b { print; exit }' "$MAP")
  if [[ -z "$line" ]]; then
    echo "UNMAPPED: $soname (base $base) - no entry in bin-link-map.txt; find the provider and extend the map" >&2
    unmapped=$((unmapped+1))
    continue
  fi
  rest=${line#"$soname"}
  use=""
  [[ "$rest" =~ use=([A-Za-z0-9_+-]+) ]] && use="${BASH_REMATCH[1]}"
  atoms=""
  for tok in $rest; do
    [[ "$tok" == use=* ]] && continue
    atoms+="$tok "
  done
  ok=0
  for dep in $atoms; do
    if rdepend_has "$dep" "$use" "$rdepend"; then ok=1; break; fi
  done
  if [[ $ok -ne 1 ]]; then
    echo "MISSING: $soname needs ${atoms% }${use:+ [$use]} - not declared in RDEPEND" >&2
    fails=$((fails+1))
  fi
done

echo "link check: $checked SONAME(s) verified, bundled/base excluded, $fails missing, $unmapped unmapped"
if [[ $fails -gt 0 || $unmapped -gt 0 ]]; then
  echo "the merged binary needs libraries its RDEPEND does not declare -" >&2
  echo "fix the ebuild (or, for UNMAPPED, the map) before this ships" >&2
  exit 1
fi
exit 0