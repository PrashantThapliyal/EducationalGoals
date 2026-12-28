#!/bin/sh
# Builds the browser preview into build/site. Usage: tools/build_web.sh /path/to/godot
# The browser is a preview only; the planned platforms are PC, iOS and Android.
set -e
cd "$(dirname "$0")/.."
mkdir -p build/web build/site
touch build/.gdignore
"$1" --headless --path . --export-release "Web preview"
cp build/web/index.js build/web/index.pck build/web/index.audio.worklet.js build/web/index.audio.position.worklet.js build/site/
gzip -9 -n -c build/web/index.wasm > build/site/engine.bin
sed -e "s/__WASM_BYTES__/$(wc -c < build/web/index.wasm | tr -d ' ')/" -e "s/__PCK_BYTES__/$(wc -c < build/web/index.pck | tr -d ' ')/" -e "s/__WASM_FILE__/engine.bin/" tools/web/index.html > build/site/index.html
ls -l build/site
