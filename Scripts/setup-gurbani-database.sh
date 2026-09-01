#!/bin/sh
set -eu

release_url="https://github.com/shabados/database/releases/download/4.8.7/database.sqlite"
expected_size="158707712"
expected_sha256="d8e071347bd5485cc6aa2533c1f51347a16ed1724b4d8abaa4939520257074c2"
destination="NitVaak/Data/Sources/gurbani.sqlite"

if [ -e "$destination" ]; then
  echo "Refusing to overwrite $destination. Remove it explicitly before updating."
  exit 1
fi

temporary_directory="$(mktemp -d)"
trap 'rm -rf "$temporary_directory"' EXIT INT TERM
download="$temporary_directory/database.sqlite"

curl --fail --location --proto '=https' --tlsv1.2 --output "$download" "$release_url"

actual_size="$(stat -f '%z' "$download")"
if [ "$actual_size" != "$expected_size" ]; then
  echo "Unexpected database size: $actual_size bytes (expected $expected_size)."
  exit 1
fi

actual_sha256="$(shasum -a 256 "$download" | awk '{print $1}')"
if [ "$actual_sha256" != "$expected_sha256" ]; then
  echo "Unexpected database SHA-256: $actual_sha256 (expected $expected_sha256)."
  exit 1
fi

integrity="$(sqlite3 "$download" 'PRAGMA quick_check;')"
if [ "$integrity" != "ok" ]; then
  echo "SQLite integrity check failed: $integrity"
  exit 1
fi

tables="$(sqlite3 "$download" "SELECT COUNT(*) FROM sqlite_master WHERE type='table' AND name IN ('lines','shabads','sources','sections','writers');")"
if [ "$tables" != "5" ]; then
  echo "Database does not match the pinned Shabad OS 4.8.7 schema."
  exit 1
fi

source_count="$(sqlite3 "$download" "SELECT COUNT(*) FROM sources WHERE name_english='Sri Guru Granth Sahib Ji';")"
if [ "$source_count" != "1" ]; then
  echo "Expected Sri Guru Granth Sahib Ji source was not found."
  exit 1
fi

mv "$download" "$destination"
echo "Installed verified Shabad OS 4.8.7 database at $destination"
echo "Run: xcodegen generate"
