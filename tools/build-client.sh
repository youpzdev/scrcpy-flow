#!/usr/bin/env bash
set -euo pipefail

if [[ $# -ne 2 ]]; then
    echo "usage: $0 BUILD_DIR SERVER_FILE" >&2
    exit 1
fi

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
msys="${MSYS2_ROOT:-/c/msys64}"
build="$(cygpath -m "$1")"
server="$(cygpath -m "$2")"

if [[ ! -x "$msys/usr/bin/bash.exe" ]]; then
    echo "MSYS2 not found: $msys" >&2
    exit 1
fi
if [[ ! -f "$server" ]]; then
    echo "server file not found: $server" >&2
    exit 1
fi

export MSYSTEM=UCRT64 CHERE_INVOKING=1
source_dir="$(cygpath -m "$root/project")"
"$msys/usr/bin/bash.exe" -lc '
set -euo pipefail
src="$(cygpath -u "$1")"
build="$(cygpath -u "$2")"
if [[ ! -f "$build/build.ninja" ]]; then
    meson setup "$build" "$src" --buildtype=release --strip -Db_lto=true \
        -Dcompile_server=false -Dportable=true \
        "-Dc_args=-ffile-prefix-map=$(cygpath -m "$src")/="
fi
ninja -C "$build"
cp "$(cygpath -u "$3")" "$build/app/scrcpy-server"
cp "$src"/app/data/{scrcpy,disconnected}.png "$build/app/"
' build-client "$source_dir" "$build" "$server"
echo "client: $build/app/scrcpy.exe"
