#!/usr/bin/env bash
# Validate this plugin without Omarchy installed. Same checks the CI workflow
# runs; run it locally with: bash scripts/validate.sh
set -euo pipefail
cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.."

command -v jq >/dev/null || { echo "jq is required" >&2; exit 1; }

test -f manifest.json || { echo "missing manifest.json" >&2; exit 1; }
jq -e '.schemaVersion == 1' manifest.json >/dev/null || { echo "schemaVersion must be 1" >&2; exit 1; }
for field in id name version kinds entryPoints; do
  jq -e "has(\"$field\")" manifest.json >/dev/null || { echo "manifest missing '$field'" >&2; exit 1; }
done
id=$(jq -r .id manifest.json)
case "$id" in omarchy.*) echo "id '$id' uses the reserved omarchy.* namespace" >&2; exit 1;; esac
test -f README.md || { echo "missing README.md" >&2; exit 1; }
test -f LICENSE || { echo "missing LICENSE" >&2; exit 1; }
while read -r ep; do
  test -f "$ep" || { echo "missing entry point: $ep" >&2; exit 1; }
done < <(jq -r '.entryPoints[]' manifest.json)

# The built-in registry: unique ids, relative paths, and every file present.
jq -e '.sections | type == "array"' sections.json >/dev/null || { echo "sections.json has no sections list" >&2; exit 1; }
dupes=$(jq -r '[.sections[].id] | group_by(.) | map(select(length > 1) | .[0]) | join(" ")' sections.json)
[ -z "$dupes" ] || { echo "sections.json repeats ids: $dupes" >&2; exit 1; }
while IFS=$'\x1f' read -r sid file page; do
  case "$file" in /*) echo "$sid: file must be relative to Deck" >&2; exit 1;; esac
  test -f "$file" || { echo "$sid: missing $file" >&2; exit 1; }
  [ -z "$page" ] || test -f "$page" || { echo "$sid: missing $page" >&2; exit 1; }
done < <(jq -r '.sections[] | [.id, .file, (.page // "")] | join("\u001f")' sections.json)
jq -e '.sections | type == "array"' catalog.json >/dev/null || { echo "catalog.json has no sections list" >&2; exit 1; }

# Presets are layouts of built-in sections only, with a title for their chip.
for f in presets/*.json; do
  bad=$(jq -r --slurpfile reg sections.json '
    ($reg[0].sections | map(.id)) as $ids
    | if .kind != "deck-layout" or (.sections | type) != "array" then "not a deck-layout"
      elif (.title // "") == "" then "no title"
      else ([.sections[] | select(.builtin != true or (.id as $i | $ids | index($i)) == null) | .id]
            | if length > 0 then "unknown or non-built-in sections: " + join(", ") else empty end)
      end' "$f") || bad="invalid JSON"
  [ -z "$bad" ] || { echo "$f: $bad" >&2; exit 1; }
done

# A section folder is not a plugin: a manifest there would make it look like one.
stray=$(find sections -mindepth 2 -maxdepth 2 -name manifest.json | head -1)
[ -z "$stray" ] || { echo "$stray: sections are not plugins and carry no manifest" >&2; exit 1; }

# Every section folder that ships deck/Section.qml is registered.
for d in sections/*/deck/Section.qml; do
  [ "$d" = sections/example/deck/Section.qml ] && continue  # the template, not a control
  jq -e --arg f "$d" 'any(.sections[]; .file == $f)' sections.json >/dev/null \
    || { echo "$d is not listed in sections.json" >&2; exit 1; }
done

# Shell scripts parse.
for f in scripts/* sections/*/scripts/* sections/*/bin/* sections/*/install.sh; do
  [ -f "$f" ] || continue
  head -1 "$f" | grep -q 'bash\|/sh' || continue
  bash -n "$f" || { echo "$f does not parse" >&2; exit 1; }
done

# Unit tests that ship with sections.
if command -v node >/dev/null; then
  for t in tests/*.test.js sections/*/tests/*.test.js; do
    [ -f "$t" ] || continue
    node "$t" >/dev/null || { echo "test failed: $t" >&2; exit 1; }
  done
fi
for t in sections/*/tests/test_*.py; do
  [ -f "$t" ] || continue
  (cd "${t%/tests/*}" && python3 "tests/${t##*/}" >/dev/null 2>&1) || { echo "test failed: $t" >&2; exit 1; }
done

command -v node >/dev/null || { echo "node is required" >&2; exit 1; }
node tests/grid-nav.test.js

echo "validate ok: $id"
