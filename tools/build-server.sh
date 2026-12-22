#!/usr/bin/env bash
set -euo pipefail

if [[ $# -ne 1 ]]; then
    echo "usage: $0 OUTPUT_DIR" >&2
    exit 1
fi

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
server="$(cygpath -m "$root/project/server")"
sdk="$(cygpath -m "${ANDROID_HOME:?set ANDROID_HOME to the Android SDK}")"
jdk="$(cygpath -u "${JAVA_HOME:-C:/Program Files/Android/Android Studio/jbr}")"
platform="$sdk/platforms/android-${ANDROID_PLATFORM:-37.0}"
tools="$sdk/build-tools/${ANDROID_BUILD_TOOLS:-37.0.0}"
version="$(sed -n 's/.*versionName "\(.*\)".*/\1/p' "$server/build.gradle")"

for required in "$platform/android.jar" "$platform/framework.aidl" "$tools/aidl.exe" "$tools/lib/d8.jar" "$jdk/bin/javac.exe"; do
    if [[ ! -f "$required" ]]; then
        echo "missing build input: $required" >&2
        exit 1
    fi
done
if [[ -z "$version" ]]; then
    echo "no versionName in $server/build.gradle" >&2
    exit 1
fi

mkdir -p "$1"
out="$(cygpath -m "$(cd "$1" && pwd)")"
work="$(cygpath -m "$(mktemp -d)")"
trap 'rm -rf "$work"' EXIT
mkdir -p "$work/gen/com/genymobile/scrcpy" "$work/classes"

cat > "$work/gen/com/genymobile/scrcpy/BuildConfig.java" <<JAVA
package com.genymobile.scrcpy;

public final class BuildConfig {
    public static final boolean DEBUG = false;
    public static final String VERSION_NAME = "$version";
}
JAVA

aidl_root="$(cygpath -w "$server/src/main/aidl")"
# gradle хочет sdk 37.2, которого у меня нет, поэтому javac и d8 руками
compile_aidl() {
    local source
    source="$(cygpath -w "$server/src/main/aidl/$1")"
    shift
    MSYS_NO_PATHCONV=1 "$tools/aidl.exe" "-o$work/gen" "-I$aidl_root" "$@" "$source"
}
compile_aidl android/content/IOnPrimaryClipChangedListener.aidl
compile_aidl android/view/IDisplayWindowListener.aidl -p "$platform/framework.aidl"

find "$server/src/main/java" "$work/gen" -name '*.java' -printf '"%p"\n' > "$work/sources.txt"
"$jdk/bin/javac.exe" -encoding UTF-8 -nowarn -source 8 -target 8 \
    -bootclasspath "$platform/android.jar;$tools/core-lambda-stubs.jar" \
    -d "$work/classes" "@$work/sources.txt"

find "$work/classes" -name '*.class' -printf '%p\n' > "$work/classes.txt"
"$jdk/bin/java.exe" -cp "$tools/lib/d8.jar" com.android.tools.r8.D8 \
    --release --min-api 21 --lib "$platform/android.jar" \
    --output "$work/server.zip" "@$work/classes.txt"

mv "$work/server.zip" "$out/scrcpy-server"
echo "$out/scrcpy-server $version $(stat -c %s "$out/scrcpy-server") bytes"
