#!/bin/bash
# Verify archive integrity and checksums for the CX204 backup.
set -u
cd "$(dirname "$0")/.." || exit 1

echo "== gzip integrity =="
find . -type f \( -name '*.tar.gz' -o -name '*.img.gz' -o -name '*.bin.gz' \) -print0 |
  while IFS= read -r -d '' f; do
    if gzip -t "$f" 2>/dev/null; then printf "OK   %s\n" "$f"; else printf "BAD  %s\n" "$f"; fi
  done

echo "== tar readability =="
find . -type f -name '*.tar.gz' -print0 |
  while IFS= read -r -d '' f; do
    if tar -tzf "$f" >/dev/null 2>&1; then printf "OK   %s\n" "$f"; else printf "BAD  %s\n" "$f"; fi
  done

echo "== checksums =="
if [ -f reports/MANIFEST.sha256 ]; then
  sha256sum -c reports/MANIFEST.sha256 --quiet && echo "MANIFEST OK"
else
  echo "MANIFEST missing; run scripts/make_manifest.sh"
fi
