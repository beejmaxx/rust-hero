#!/bin/sh

set -eu

project_dir=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
output_path=${1:-"$project_dir/output/pdf/rust-hero.pdf"}
print_page="$project_dir/book/print.html"

mdbook build "$project_dir"
mkdir -p "$(dirname -- "$output_path")"

if command -v google-chrome >/dev/null 2>&1; then
    chrome=google-chrome
elif command -v chromium >/dev/null 2>&1; then
    chrome=chromium
elif command -v chromium-browser >/dev/null 2>&1; then
    chrome=chromium-browser
elif [ -x "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome" ]; then
    chrome="/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
else
    echo "Chrome or Chromium is required to generate the PDF." >&2
    exit 1
fi

"$chrome" \
    --headless \
    --disable-gpu \
    --no-pdf-header-footer \
    --print-to-pdf="$output_path" \
    "file://$print_page"

echo "Created $output_path"
