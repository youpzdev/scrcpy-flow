#!/usr/bin/env bash
set -euo pipefail

if [[ $# -ne 4 ]]; then
    echo "usage: $0 CLIENT_BUILD_DIR SCRCPY_WIN64_ZIP VC_REDIST_CRT_DIR OUTPUT_DIR" >&2
    exit 1
fi

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
client="$1/app"
upstream_zip="$2"
crt="$3"
version="$(sed -n 's/^version: \(.*\)+.*/\1/p' "$root/launcher/pubspec.yaml")"
name="scrcpy-flow-win64-v$version"
launcher="$root/launcher/build/windows/x64/runner/Release"

# dll и adb из официального архива 5.1, от msys2 их под сотню на 140 мб, нахуй надо
upstream_sha=c605b06a5875f54dcceecc499dcee0eca0e3102ecfacf738660c12dbcbdc78d4
echo "$upstream_sha *$upstream_zip" | sha256sum --check --quiet

mkdir -p "$4"
out="$(cd "$4" && pwd)"
if [[ -e "$out/$name" ]]; then
    echo "already exists: $out/$name" >&2
    exit 1
fi
mkdir "$out/$name"
cp -r "$launcher"/{scrcpy-flow.exe,flutter_windows.dll,data} "$out/$name/"
cp "$client"/{scrcpy.exe,scrcpy-server,scrcpy.png,disconnected.png} "$out/$name/"
unzip -qj "$upstream_zip" '*/*.dll' '*/adb.exe' -d "$out/$name"
cp "$crt"/{msvcp140,vcruntime140,vcruntime140_1}.dll "$out/$name/"
cp "$root/LICENSE" "$root/NOTICE" "$out/$name/"

cd "$out"
/c/Windows/System32/tar.exe -a -cf "$name.zip" "$name"
sha256sum "$name.zip" > SHA256SUMS.txt
echo "$out/$name.zip $(stat -c %s "$name.zip") bytes"
