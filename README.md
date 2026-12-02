# wasm3-apple

A static [Wasm3](https://github.com/wasm3/wasm3) XCFramework for Apple apps, modeled on [curl-apple](https://github.com/nohackjustnoobb/curl-apple).

| Platform                 | Architectures   | Minimum version              |
| ------------------------ | --------------- | ---------------------------- |
| iOS and iPadOS devices   | arm64           | 15.0                         |
| iOS and iPadOS Simulator | arm64, x86_64   | 15.0                         |
| macOS                    | arm64, x86_64   | 12.0                         |
| Mac Catalyst             | arm64, x86_64   | 15.0                         |
| tvOS devices             | arm64           | 15.0                         |
| tvOS Simulator           | arm64, x86_64   | 15.0                         |
| watchOS devices          | arm64, arm64_32 | 26.0 (arm64), 9.0 (arm64_32) |
| watchOS Simulator        | arm64, x86_64   | 9.0                          |
| visionOS devices         | arm64           | 1.0                          |
| visionOS Simulator       | arm64, x86_64   | 1.0                          |

The XCFramework exposes the core Wasm3 C API for loading WebAssembly modules, binding host functions, and calling exports. The build has WASI disabled and requires no third-party libraries at link time. The iOS and iPadOS device libraries use Wasm3’s explicit memory bounds checks so apps can load WebAssembly without the Extended Virtual Addressing entitlement. Wasm3 would require a port to replace the file I/O and POSIX APIs unavailable in DriverKit.

## Use in Xcode

1. Download `wasm3.xcframework.zip` from a release or build it locally.
2. Run `shasum -a 256 wasm3.xcframework.zip` and compare the result with the checksum from the release or build output, then unzip it.
3. Add `wasm3.xcframework` to your target under **General** → **Frameworks, Libraries, and Embedded Content** and select **Do Not Embed**.
4. Use `import wasm3` in Swift or `#include <wasm3.h>` in C and C++.

## Build locally

Install Xcode 26 or later with the macOS, iOS, tvOS, watchOS, and visionOS SDKs, including their simulator SDKs, and CMake 3.15 or later. Make sure the full Xcode installation is selected with `xcode-select`.

```sh
./build-apple.sh            # latest GitHub release
./build-apple.sh v0.9.0     # specify an upstream tag
```

The script downloads the requested Wasm3 source and writes `wasm3.xcframework` and `wasm3.xcframework.zip` to the repository root. The bundle includes the upstream MIT license.

## Releases

The GitHub Actions workflow uses the upstream GitHub Latest release on pushes to `master`, daily, and when manually dispatched from `master`. It publishes the ZIP and its SHA-256 checksum under the upstream version tag.
