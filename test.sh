#!/bin/bash
set -eu
dir=$(mktemp -d)
cat > "$dir/mock" <<'MOCK'
#!/bin/sh
echo "$2" >> "$(dirname "$0")/log"
exit 75
MOCK
chmod +x "$dir/mock"
"work/SZUT 校园网认证.app/Contents/MacOS/SZUTWatch" "$dir/mock" &
pid=$!
trap 'kill "$pid" 2>/dev/null || true; rm -rf "$dir"' EXIT
sleep 22
cat "$dir/log"
test "$(wc -l < "$dir/log")" -eq 3
kill -USR1 "$pid"
sleep 1
test "$(tail -1 "$dir/log")" = 手动
