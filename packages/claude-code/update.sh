#!/usr/bin/env bash
set -euo pipefail

base=https://downloads.claude.ai/claude-code-releases
version=${1:-$(curl -fsSL "$base/latest")}

curl -fsSL "$base/$version/manifest.json" |
  jq '{
    version,
    hashes: .platforms | with_entries(select(.key | startswith("darwin-"))) | map_values(.checksum)
  }' >"$(dirname "$0")/sources.json"
