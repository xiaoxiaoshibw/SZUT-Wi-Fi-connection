#!/bin/zsh
set -eu
profile="$HOME/Library/Application Support/SZUT-Portal-Chrome"
mkdir -p -m 700 "$profile"
/usr/bin/open -n -a "Google Chrome" --args --user-data-dir="$profile" --no-proxy-server --no-first-run --no-default-browser-check --disable-sync --new-window 'http://captive.apple.com/hotspot-detect.html'
