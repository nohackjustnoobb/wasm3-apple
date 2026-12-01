#!/bin/bash
set -euo pipefail

usage() {
    echo "Usage: $0 [wasm3 version]"
    echo "Builds wasm3.xcframework and wasm3.xcframework.zip. Default: the latest GitHub release."
}

if [[ ${1:-} == --help ]]; then
    usage
    exit 0
fi

if [[ $# -gt 1 ]]; then
    usage >&2
    exit 2
fi

version=${1:-}
if [[ -z $version ]]; then
    version=$(curl --fail --silent --show-error --location --retry 3 \
        "https://api.github.com/repos/wasm3/wasm3/releases/latest" \
        | plutil -extract tag_name raw -o - -)
fi
version=${version#v}
if [[ ! $version =~ ^[0-9]+\.[0-9]+\.[0-9]+(-[0-9A-Za-z.-]+)?$ ]]; then
    usage >&2
    exit 2
fi

if ! command -v cmake >/dev/null; then
    echo "CMake is required to build wasm3." >&2
    exit 1
fi

root=$(cd "$(dirname "$0")" && pwd -P)
mkdir -p "$root/build"
work=$(mktemp -d "$root/build/run.XXXXXX")
trap 'rm -rf "$work"' EXIT

echo "Downloading wasm3 v$version"
source="$work/source"
mkdir "$source"
curl --fail --silent --show-error --location --retry 3 \
    "https://codeload.github.com/wasm3/wasm3/tar.gz/refs/tags/v$version" \
    --output "$work/wasm3.tar.gz"
tar -xzf "$work/wasm3.tar.gz" --strip-components 1 -C "$source"

headers="$work/Headers"
mkdir "$headers"
cp "$source/source/wasm3.h" "$source/source/wasm3_defs.h" "$headers/"
cat > "$headers/module.modulemap" <<'MODULEMAP'
module wasm3 {
    header "wasm3.h"
    export *
}
MODULEMAP

xcframework_args=()
jobs=$(sysctl -n hw.logicalcpu)

build_platform() {
    local platform=$1 sdk=$2
    shift 2

    local sdk_path clang target arch slice library
    local libraries=()
    sdk_path=$(xcrun --sdk "$sdk" --show-sdk-path)
    clang=$(xcrun --sdk "$sdk" --find clang)
    for target in "$@"; do
        arch=${target%%-*}
        echo "Building wasm3 for $platform ($arch)"
        slice="$work/$platform/$arch"
        cmake -S "$root" -B "$slice" -G "Unix Makefiles" \
            -DWASM3_SOURCE_DIR="$source" \
            -DCMAKE_BUILD_TYPE=Release \
            -DCMAKE_C_COMPILER="$clang" \
            -DCMAKE_C_COMPILER_TARGET="$target" \
            -DCMAKE_OSX_SYSROOT="$sdk_path" \
            -DCMAKE_OSX_DEPLOYMENT_TARGET= \
            -DCMAKE_TRY_COMPILE_TARGET_TYPE=STATIC_LIBRARY \
            -DCMAKE_ARCHIVE_OUTPUT_DIRECTORY="$slice"
        cmake --build "$slice" --target m3 --parallel "$jobs"
        libraries+=("$slice/libm3.a")
    done

    library="$work/$platform/libwasm3.a"
    if [[ ${#libraries[@]} -eq 1 ]]; then
        cp "${libraries[0]}" "$library"
    else
        xcrun lipo -create "${libraries[@]}" -output "$library"
    fi
    xcframework_args+=(-library "$library" -headers "$headers")
}

build_platform ios iphoneos arm64-apple-ios15.0
build_platform ios-simulator iphonesimulator arm64-apple-ios15.0-simulator x86_64-apple-ios15.0-simulator
build_platform macos macosx arm64-apple-macos12.0 x86_64-apple-macos12.0
build_platform mac-catalyst macosx arm64-apple-ios15.0-macabi x86_64-apple-ios15.0-macabi
build_platform tvos appletvos arm64-apple-tvos15.0
build_platform tvos-simulator appletvsimulator arm64-apple-tvos15.0-simulator x86_64-apple-tvos15.0-simulator
build_platform watchos watchos arm64-apple-watchos26.0 arm64_32-apple-watchos9.0
build_platform watchos-simulator watchsimulator arm64-apple-watchos9.0-simulator x86_64-apple-watchos9.0-simulator
build_platform visionos xros arm64-apple-xros1.0
build_platform visionos-simulator xrsimulator arm64-apple-xros1.0-simulator x86_64-apple-xros1.0-simulator

bundle=wasm3.xcframework
xcodebuild -create-xcframework "${xcframework_args[@]}" -output "$work/$bundle"
plutil -insert CFBundleVersion -string "$version" "$work/$bundle/Info.plist"
cp "$source/LICENSE" "$work/$bundle/LICENSE"
ditto -c -k --norsrc --keepParent "$work/$bundle" "$work/$bundle.zip"

rm -rf "$root/$bundle"
mv "$work/$bundle" "$root/$bundle"
mv -f "$work/$bundle.zip" "$root/$bundle.zip"

echo "Created $root/$bundle"
shasum -a 256 "$root/$bundle.zip"
