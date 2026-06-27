#!/usr/bin/env bash
#
# Build the Embedded Swift standard library module for the Wii's PowerPC target
# (powerpc-none-none-eabi) WITHOUT building the whole Swift toolchain.
#
# It reuses an existing prebuilt Swift toolchain's `swiftc` to compile the core
# stdlib sources from a Swift source checkout into a single embedded
# `Swift.swiftmodule`, then installs it next to the toolchain's other embedded
# targets so `swiftc -target powerpc-none-none-eabi -enable-experimental-feature
# Embedded` can find `import Swift`.
#
# This mirrors the single whole-module compile that
# stdlib/public/core/CMakeLists.txt performs for each embedded target triple.
# Note: this gets `import Swift` to resolve, but actually generating PowerPC code
# additionally requires the clang/LLVM Swift calling-convention patch (patches/).
set -euo pipefail

# --- Configuration ---------------------------------------------------------
SWIFT_SRC="${SWIFT_SRC:-$HOME/Developer/swift}"
TOOLCHAIN="${TOOLCHAIN:-$HOME/Library/Developer/Toolchains/swift-latest.xctoolchain}"
TRIPLE="powerpc-none-none-eabi"
WORK="${WORK:-/tmp/ppc-stdlib}"

SWIFTC="$TOOLCHAIN/usr/bin/swiftc"
RESOURCE_DIR="$TOOLCHAIN/usr/lib/swift"
CORE="$SWIFT_SRC/stdlib/public/core"
GYB="$SWIFT_SRC/utils/gyb"

echo "Swift source : $SWIFT_SRC"
echo "Toolchain    : $TOOLCHAIN"
echo "Work dir     : $WORK"

mkdir -p "$WORK/gen"

# --- 1. Generate the .gyb sources (32-bit word size for PowerPC) ------------
GYB_FLAGS=(
  -D CMAKE_SIZEOF_VOID_P=4
  -D "unicodeGraphemeBreakPropertyFile=$SWIFT_SRC/utils/UnicodeData/GraphemeBreakProperty.txt"
  -D "unicodeGraphemeBreakTestFile=$SWIFT_SRC/utils/UnicodeData/GraphemeBreakTest.txt"
)

grep -oE "EMBEDDED [A-Za-z0-9_+./-]+\.swift\.gyb\b" "$CORE/CMakeLists.txt" | awk '{print $2}' | sort -u > "$WORK/gyb.txt"
echo "Generating $(wc -l < "$WORK/gyb.txt" | tr -d ' ') gyb sources..."
while read -r g; do
  [ -n "$g" ] || continue
  python3 "$GYB" "${GYB_FLAGS[@]}" -o "$WORK/gen/${g%.gyb}" "$CORE/$g"
done < "$WORK/gyb.txt"

# --- 2. Collect the embedded source list -----------------------------------
# Plain EMBEDDED .swift sources (excluding the .swift.gyb outputs we just made).
grep -oE "EMBEDDED [A-Za-z0-9_+./-]+\.swift\b" "$CORE/CMakeLists.txt" | awk '{print $2}' | sort -u > "$WORK/plain.txt"

# Sources appended to the embedded set outside the marker list (see
# stdlib/public/core/CMakeLists.txt: SIMD vectors + Embedded-only runtime).
for extra in SIMDVector.swift EmbeddedCasting.swift EmbeddedRuntime.swift \
             EmbeddedStubs.swift EmbeddedPrint.swift; do
  echo "$extra" >> "$WORK/plain.txt"
done
sort -u "$WORK/plain.txt" -o "$WORK/plain.txt"

: > "$WORK/sources.txt"
while read -r f; do
  [ -n "$f" ] || continue
  if [ -f "$CORE/$f" ]; then
    echo "$CORE/$f" >> "$WORK/sources.txt"
  elif [ -f "$WORK/gen/$f" ]; then
    echo "$WORK/gen/$f" >> "$WORK/sources.txt"
  else
    echo "WARNING: source not found: $f" >&2
  fi
done < "$WORK/plain.txt"
echo "Collected $(wc -l < "$WORK/sources.txt") source files."

# --- 3. Compile the embedded Swift module for PowerPC ----------------------
FEATURES=(
  Embedded Macros FreestandingMacros Extern BitwiseCopyable ValueGenerics
  AddressableParameters AddressableTypes AllowUnsafeAttribute
  SuppressedAssociatedTypesWithDefaults Reparenting Lifetimes
  BorrowAndMutateAccessors BorrowInout
  # The snapshot compiler still spells the lifetime feature with its older name.
  LifetimeDependence
)
FEATURE_FLAGS=()
for f in "${FEATURES[@]}"; do FEATURE_FLAGS+=(-enable-experimental-feature "$f"); done

mkdir -p "$WORK/out"

set -x
"$SWIFTC" \
  -target "$TRIPLE" \
  -resource-dir "$RESOURCE_DIR" \
  -O -wmo \
  -parse-stdlib -nostdimport \
  -module-name Swift \
  -module-link-name swiftCore \
  "${FEATURE_FLAGS[@]}" \
  -Xfrontend -enable-experimental-concise-pound-file \
  -strict-memory-safety \
  -plugin-path "$TOOLCHAIN/usr/lib/swift/host/plugins" \
  -Xcc -ffreestanding \
  -emit-module -emit-module-path "$WORK/out/Swift.swiftmodule" \
  @"$WORK/sources.txt"
set +x

echo
echo "Built: $WORK/out/Swift.swiftmodule"
echo "To install into the toolchain's embedded modules, run:"
echo "  mkdir -p '$RESOURCE_DIR/embedded/Swift.swiftmodule'"
echo "  cp '$WORK/out/Swift.swiftmodule' '$RESOURCE_DIR/embedded/Swift.swiftmodule/$TRIPLE.swiftmodule'"
