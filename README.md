# swift-embedded-wii

Embedded Swift for the Nintendo Wii.

A "Hello World" homebrew application written in [Embedded Swift][embedded] and
linked against [libogc] with the [devkitPPC] toolchain. It is a direct port of
the classic devkitPro C template: it brings up video, initialises a text
console, prints `Hello World!`, and returns to the loader when **HOME** is
pressed.

```
Sources/main.swift          The Swift port (mirrors the C template)
Support/BridgingHeader.h    C interop: libogc headers + shims for macros
Support/shims.c             posix_memalign shim for the Embedded Swift allocator
Makefile                    swiftc -> PowerPC .o -> link -> .dol
tools/build-ppc-stdlib.sh   Build the powerpc embedded stdlib without a full build
patches/                    LLVM/clang patch: 32-bit PowerPC Swift calling convention
```

## How it works

The Wii's Broadway CPU is a 32-bit big-endian PowerPC 750. Embedded Swift
compiles through LLVM, whose PowerPC backend emits `elf32-powerpc`, so Swift
code can be produced for the Wii directly. All hardware access goes through
libogc via C interop — the Swift in `main.swift` is a thin, readable mirror of
the original C. `Support/BridgingHeader.h` pulls in the libogc headers and adds
small `static inline` shims for the pieces libogc exposes as function-like
macros (e.g. `MEM_K0_TO_K1`), which the Clang importer cannot surface on its own.

## Prerequisites

### 1. devkitPPC, libogc, and tools

```sh
sudo dkp-pacman -S wii-dev   # devkitPPC, libogc, libfat, tools, ...
export DEVKITPRO=/opt/devkitpro
export DEVKITPPC=$DEVKITPRO/devkitPPC
```

### 2. A patched Swift toolchain for PowerPC

PowerPC is not a supported Swift target out of the box; two changes are needed,
both built into a toolchain once:

1. **Embedded stdlib for `powerpc-none-none-eabi`.** A stock toolchain ships
   prebuilt embedded modules only for ARM/RISC-V/x86/wasm/AVR. Register the
   triple in `stdlib/public/CMakeLists.txt` and build with
   `--build-embedded-stdlib-cross-compiling`. (Or, to avoid a full build, use
   [`tools/build-ppc-stdlib.sh`](tools/build-ppc-stdlib.sh), which compiles just
   the embedded `Swift.swiftmodule` for PowerPC with an existing `swiftc`.)
   Without this, `import Swift` fails for the target.

2. **PowerPC `swiftcc` support in clang/LLVM.** Stock clang initializes no
   `SwiftABIInfo` for 32-bit PowerPC, so IRGen aborts with
   `Assertion failed: SwiftInfo && "Swift ABI info has not been initialized"`.
   The patch in [`patches/`](patches/) adds a `PPC32SwiftABIInfo` and accepts
   `swiftcc`/`swifttailcc` in the 32-bit SVR4 call lowering.

A toolchain built from a Swift checkout that includes both changes can target
the Wii. On a disk-constrained machine, build to an external volume via
`build-script --build-dir <path>`.

## Build

```sh
# Point SWIFTC at the patched compiler (a build tree or an installed toolchain):
make SWIFTC=/path/to/build/swift-macosx-arm64/bin/swiftc
```

Useful overrides: `DEVKITPRO`, `DEVKITPPC`, `SWIFTC` (or `SWIFT_TOOLCHAIN` for an
`.xctoolchain` layout).

The build compiles `Sources/main.swift` to a PowerPC object, links it with
libogc plus `Support/shims.c` (a `posix_memalign` shim, since the Embedded Swift
allocator needs it and newlib lacks it), and packages `hello.dol` via `elf2dol`.

## Run

* **Dolphin emulator:** open `hello.dol` (or `Dolphin -b -e hello.dol`).
* **Real hardware:** with the Homebrew Channel running and `wiiload` reachable,
  `make run WIILOAD=tcp:<wii-ip>`.

## Status

**Working.** With a toolchain built from the two changes above, `make` produces
a valid `hello.dol`: a big-endian PowerPC Wii executable (entry `0x80003f00`)
that links Swift `main` against libogc. Boots in Dolphin and on hardware via the
Homebrew Channel.

[embedded]: https://github.com/swiftlang/swift-evolution/blob/main/visions/embedded-swift.md
[libogc]: https://github.com/devkitPro/libogc
[devkitPPC]: https://devkitpro.org/wiki/Getting_Started
