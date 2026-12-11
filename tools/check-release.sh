#!/usr/bin/env bash
# Release hygiene: the places that carry the plugin's version or name must agree, and each skill's
# folder must match its `name:`. Reads files only. Run from anywhere: bash tools/check-release.sh
set -u
cd "$(dirname "$0")/.."

fail=0
bad() { echo "FAIL: $*"; fail=1; }

plugin_name=$(jq -r .name .claude-plugin/plugin.json)
plugin_version=$(jq -r .version .claude-plugin/plugin.json)

# the generator string that architecture-md writes into every ARCHITECTURE.md
generator=$(sed -n 's/^generator: architecture-md \(.*\)$/\1/p' skills/architecture-md/references/sections.md | head -1)
[ "$generator" = "$plugin_version" ] \
  || bad "sections.md writes 'architecture-md $generator' but plugin.json version is $plugin_version"

# the marketplace lists this plugin, installed from this repo
[ "$(jq -r --arg n "$plugin_name" '[.plugins[] | select(.name == $n)] | length' .claude-plugin/marketplace.json)" = 1 ] \
  || bad "marketplace.json does not list $plugin_name exactly once"
[ "$(jq -r --arg n "$plugin_name" '.plugins[] | select(.name == $n) | .source' .claude-plugin/marketplace.json)" = "./" ] \
  || bad "marketplace.json source for $plugin_name is not ./"

# each skill folder has a SKILL.md whose name matches the folder
for dir in skills/*/; do
  skill=$(basename "$dir")
  [ -f "$dir/SKILL.md" ] || { bad "$dir has no SKILL.md"; continue; }
  name=$(sed -n 's/^name: *\(.*\)$/\1/p' "$dir/SKILL.md" | head -1)
  [ "$name" = "$skill" ] || bad "$dir/SKILL.md has name '$name'"
done

[ "$fail" = 0 ] && echo "ok: $plugin_name $plugin_version"
exit "$fail"
