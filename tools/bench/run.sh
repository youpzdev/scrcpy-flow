#!/usr/bin/env bash
set -euo pipefail

if [[ $# -lt 3 ]]; then
    echo "usage: $0 CLIENT_DIR LOG_FILE SECONDS [scrcpy options]" >&2
    exit 1
fi

client="$1"
log="$2"
seconds="$3"
shift 3

export ADB="${ADB:?set ADB to the path of adb.exe}"
export PATH="${MSYS2_ROOT:-/c/msys64}/ucrt64/bin:$PATH"
export MSYS_NO_PATHCONV=1
mkdir -p "$(dirname "$log")"

code=0
(cd "$client" && timeout "$((seconds + 20))" ./scrcpy.exe --no-control --no-audio --print-latency \
    --time-limit="$seconds" "$@") > "$log" 2>&1 || code=$?
if [[ $code -ne 0 ]]; then
    echo "scrcpy exited with $code, log: $log" >&2
    tail -15 "$log" >&2
    exit "$code"
fi
