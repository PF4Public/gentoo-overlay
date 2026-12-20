#!/usr/bin/env bash
# Rewrite a -bin ebuild's SRC_URI (and the debug USE flag in IUSE) for the
# release binary. Called by the *-release workflows' "Bump -bin ebuild" step
# after the ebuild is created from the template and its DL_URL/KEYWORDS are
# set, and before the Manifest entry is appended.
#
# Usage: rewrite-bin-ebuild.sh TARGET BIN TWO_BINARY [RELDIR]
#   TARGET      path to the -bin ebuild
#   BIN         release tarball name for this run (x86-64[-debug].tar.bz2)
#   TWO_BINARY  "true" when the release already carries the other variant, so
#               the ebuild must expose both binaries via the debug USE flag;
#               "false" points SRC_URI at the single BIN and leaves no debug
#               flag (a stale one from a Case B template is removed)
#   RELDIR      dir holding this run's release file(s), cwd-relative (default
#               "release"); when <BIN>.?? parts are found there (a split debug
#               tarball - GitHub's 2 GiB per-asset cap), SRC_URI gets one pair
#               per part and an src_unpack reassembly is appended to the
#               ebuild
set -euo pipefail

target="$1"
bin="$2"
two="$3"
rel="${4:-release}"

# split debug releases publish <bin> as <bin>.00, <bin>.01, ...; detect them
parts=()
if compgen -G "${rel}/${bin}.??" > /dev/null; then
  while IFS= read -r p; do parts+=("$(basename "$p")"); done < <(compgen -G "${rel}/${bin}.??" | sort)
fi
parts_joined="${parts[*]-}"

# SRC_URI: replace the whole assignment, from the opener line through the line
# carrying the closing quote. Case A points at one binary (or its split parts);
# Case B nests both variants under debug?/!debug?. Parens balance across the
# group in every case. The leading tabs match the ebuilds' indentation.
awk -v bin="$bin" -v two="$two" -v parts="$parts_joined" '
  BEGIN { n = split(parts, P, " ") }
  /^SRC_URI="/ {
    print "SRC_URI=\""
    if (two == "true") {
      # debug side (possibly split into parts) + normal side (always single)
      if (n > 0) {
        for (i = 1; i <= n; i++) {
          lead = (i == 1) ? "\tamd64? ( debug? ( " : "\t\t"
          tail = (i == n) ? " )" : ""
          print lead "${DL_URL}/" P[i] " -> ${PF}-" P[i] tail
        }
        print "\t\t!debug? ( ${DL_URL}/x86-64.tar.bz2 -> ${PF}-x86-64.tar.bz2 ) )\""
      } else {
        print "\tamd64? ( debug? ( ${DL_URL}/x86-64-debug.tar.bz2 -> ${PF}-x86-64-debug.tar.bz2 )"
        print "\t\t!debug? ( ${DL_URL}/x86-64.tar.bz2 -> ${PF}-x86-64.tar.bz2 ) )\""
      }
    } else {
      if (n > 0) {
        for (i = 1; i <= n; i++) {
          lead = (i == 1) ? "\tamd64? ( " : "\t\t"
          tail = (i == n) ? " )\"" : ""
          print lead "${DL_URL}/" P[i] " -> ${PF}-" P[i] tail
        }
      } else {
        print "\tamd64? ( ${DL_URL}/" bin " -> ${PF}-" bin " )\""
      }
    }
    skip = 1
    next
  }
  skip { if (/"$/) skip = 0; next }
  { print }
' "$target" > "$target.tmp" && mv "$target.tmp" "$target"

# IUSE: declare debug exactly when the release carries both variants. The flag
# list is rebuilt from scratch so a stale debug (Case B -> A, a new version
# copied from a Case B template) is dropped while an existing list keeps its
# other flags; an IUSE line is inserted after SLOT (the canonical position)
# when the ebuild has none.
iuse_val=$(sed -nE 's/^IUSE="(.*)"$/\1/p' "$target" | head -1)
toks=()
keep=()
if [[ -n "$iuse_val" ]]; then read -ra toks <<< "$iuse_val"; fi
for t in "${toks[@]}"; do
  if [[ "$t" != "debug" ]]; then keep+=("$t"); fi
done
if [[ "$two" == "true" ]]; then keep+=("debug"); fi

if [[ ${#keep[@]} -eq 0 ]]; then
  sed -E -i '/^IUSE="/d' "$target"
elif [[ -n "$iuse_val" ]]; then
  sed -E -i "s|^IUSE=\"[^\"]*\"$|IUSE=\"${keep[*]}\"|" "$target"
else
  awk -v v="${keep[*]}" '{ print } /^SLOT=/ && !ins { print "IUSE=\"" v "\""; ins=1 }' \
    "$target" > "$target.tmp" && mv "$target.tmp" "$target"
fi

# split debug releases: append the src_unpack that reassembles the parts.
# Extraction is explicit (tar -C "${S}") so it does not depend on portage's
# default src_unpack semantics; the ebuild vars stay literal, the bin name is
# baked in here.
if [[ ${#parts[@]} -gt 0 ]]; then
  # a template should never carry one, but a duplicate definition would win
  sed -i '/^src_unpack()/,/^\}/d' "$target"
  if [[ "$two" == "true" ]]; then
    fn="src_unpack() {
	if use debug; then
		# the debug release asset is split (GitHub 2 GiB per-asset cap):
		# reassemble the parts, then extract into \${S}
		cat \"\${DISTDIR}\"/\${PF}-${bin}.?? > \"\${T}\"/${bin} || die \"failed to reassemble the split debug tarball\"
		tar -xjf \"\${T}\"/${bin} -C \"\${S}\" || die \"failed to extract the reassembled debug tarball\"
	else
		tar -xjf \"\${DISTDIR}\"/\${PF}-x86-64.tar.bz2 -C \"\${S}\" || die \"failed to extract the tarball\"
	fi
}"
  else
    fn="src_unpack() {
	# the release asset is split (GitHub 2 GiB per-asset cap): reassemble
	# the parts, then extract into \${S}
	cat \"\${DISTDIR}\"/\${PF}-${bin}.?? > \"\${T}\"/${bin} || die \"failed to reassemble the split debug tarball\"
	tar -xjf \"\${T}\"/${bin} -C \"\${S}\" || die \"failed to extract the reassembled debug tarball\"
}"
  fi
  printf '\n%s\n\n' "$fn" >> "$target"
fi