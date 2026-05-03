#!/usr/bin/env bash
set -e

# e.g if 35 is version number
# Usage: bash build_script.sh 35
# Usage: ./build_script.sh 35
[ $# -eq 1 ] || { echo "Usage: $0 <version>"; exit 1; }

VER="$1"
MAN="release/V${VER}.txt"
OUT="sql/V${VER}__deploy.sql"

# Check if txt file exists
if [ ! -f "$MAN" ]; then
  echo "Version file not found: $MAN"
  echo "Please create $MAN file with sql paths to include."
  exit 1
fi

# Check if that version already exists
if [ -f "$OUT" ]; then
  echo "Version V${VER} already exists: $OUT"
  echo "Use a new version number."
  exit 1
fi

mkdir -p sql
echo "-- GENERATED from $MAN. Do not edit it manually." > "$OUT"

# Read all paths
while IFS= read -r path || [ -n "$path" ]; do
  [ -z "$path" ] && continue
  path="${path%$'\r'}"
  echo >> "$OUT"
  echo "-- >>> $path" >> "$OUT"
  cat "$path" >> "$OUT"
done < "$MAN"

echo "Built $OUT"
