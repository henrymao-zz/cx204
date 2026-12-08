#!/bin/sh
# Generate checksums for every file in the backup.
set -e
cd "$(dirname "$0")/.." || exit 1
find . -type f ! -path './reports/MANIFEST.sha256' -print0 | sort -z | xargs -0 sha256sum > reports/MANIFEST.sha256
echo "wrote reports/MANIFEST.sha256 ($(wc -l < reports/MANIFEST.sha256) files)"
