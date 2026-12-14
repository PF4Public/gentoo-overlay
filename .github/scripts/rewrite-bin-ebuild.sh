#!/usr/bin/env bash
# Rewrite a -bin ebuild's SRC_URI (and the debug USE flag in IUSE) for the
# release binary. Called by the *-release workflows' "Bump -bin ebuild" step
# after the ebuild is created from the template and its DL_URL/KEYWORDS are
# set, and before the Manifest entry is appended.
#
# Usage: rewrite-bin-ebuild.sh TARGET BIN TWO_BINARY
#   TARGET      path to the -bin ebuild
#   BIN         release tarball name for this run (x86-64[-debug].tar.bz2)
#   TWO_BINARY  "true" when the release already carries the other variant, so
#               the ebuild must expose both binaries via the debug USE flag;
#               "false" points SRC_URI at the single BIN and leaves no debug
#               flag (a stale one from a Case B template is removed)
set -euo pipefail

target="$1"
bin="$2"
two="$3"

# SRC_URI: replace the whole assignment, from the opener line through the line
# carrying the closing quote. Case A points at one binary; Case B nests both
# under debug?/!debug?. The leading tabs match the ebuilds' indentation.
awk -v bin="$bin" -v two="$two" '
  /^SRC_URI="/ {
    print "SRC_URI=\""
    if (two == "true") {
      print "\tamd64? ( debug? ( ${DL_URL}/x86-64-debug.tar.bz2 -> ${PF}-x86-64-debug.tar.bz2 )"
      print "\t\t!debug? ( ${DL_URL}/x86-64.tar.bz2 -> ${PF}-x86-64.tar.bz2 )\""
    } else {
      print "\tamd64? ( ${DL_URL}/" bin " -> ${PF}-" bin " )\""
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