# Embedded Swift "Hello World" for the Nintendo Wii.
#
# Compiles Sources/main.swift to a PowerPC object file with Embedded Swift,
# then links it against libogc using the devkitPPC toolchain and packages the
# result as a .dol that runs on the Wii (or in the Dolphin emulator).
#
# Prerequisites (see README.md for details):
#   * devkitPPC + libogc + tools (devkitPro), with $DEVKITPRO set.
#   * A Swift toolchain whose Embedded stdlib has been built for
#     powerpc-none-none-eabi AND whose clang/LLVM has the 32-bit PowerPC Swift
#     calling-convention patch (see patches/). Point SWIFTC at its swiftc.

#---------------------------------------------------------------------------------
# Toolchain locations
#---------------------------------------------------------------------------------
DEVKITPRO       ?= /opt/devkitpro
DEVKITPPC       ?= $(DEVKITPRO)/devkitPPC
LIBOGC          := $(DEVKITPRO)/libogc
LIBOGC_INC      := $(LIBOGC)/include
LIBOGC_LIB      := $(LIBOGC)/lib/wii

# Swift compiler that can target powerpc-none-none-eabi in Embedded mode.
# Override on the command line, e.g.
#   make SWIFTC=/path/to/build/swift-macosx-arm64/bin/swiftc
# For an installed .xctoolchain, SWIFT_TOOLCHAIN points at its root instead.
SWIFT_TOOLCHAIN ?= $(HOME)/Library/Developer/Toolchains/swift-latest.xctoolchain
SWIFTC          ?= $(SWIFT_TOOLCHAIN)/usr/bin/swiftc

PREFIX          := $(DEVKITPPC)/bin/powerpc-eabi-
CC              := $(PREFIX)gcc
ELF2DOL         := $(DEVKITPRO)/tools/bin/elf2dol
WIILOAD         := $(DEVKITPRO)/tools/bin/wiiload

#---------------------------------------------------------------------------------
# Project
#---------------------------------------------------------------------------------
TARGET          := hello
BUILD           := build
SOURCES         := Sources/main.swift
BRIDGING_HEADER := Support/BridgingHeader.h

#---------------------------------------------------------------------------------
# Flags
#---------------------------------------------------------------------------------
# Wii machine description, matching devkitPPC's wii_rules.
MACHDEP         := -DGEKKO -mrvl -mcpu=750 -meabi -mhard-float

# Swift frontend flags. The -Xcc flags are forwarded to the Clang importer so it
# parses the libogc headers (HW_RVL selects the Wii platform; the GCC-only
# machine flags like -meabi/-mhard-float are intentionally NOT forwarded because
# clang rejects them).
SWIFT_FLAGS     := \
	-target powerpc-none-none-eabi \
	-enable-experimental-feature Embedded \
	-wmo -Osize -parse-as-library \
	-import-objc-header $(BRIDGING_HEADER) \
	-Xcc -DGEKKO -Xcc -DHW_RVL \
	-Xcc -I$(LIBOGC_INC) \
	-Xcc -I$(DEVKITPPC)/powerpc-eabi/include

LDFLAGS         := -g $(MACHDEP) -Wl,-Map,$(BUILD)/$(TARGET).map
LIBS            := -lwiiuse -lbte -logc -lm

#---------------------------------------------------------------------------------
# Rules
#---------------------------------------------------------------------------------
.PHONY: all run clean
all: $(TARGET).dol

$(BUILD):
	@mkdir -p $@

$(BUILD)/main.o: $(SOURCES) $(BRIDGING_HEADER) | $(BUILD)
	$(SWIFTC) $(SWIFT_FLAGS) -c $(SOURCES) -o $@

$(BUILD)/shims.o: Support/shims.c | $(BUILD)
	$(CC) $(MACHDEP) -O2 -c $< -o $@

$(TARGET).elf: $(BUILD)/main.o $(BUILD)/shims.o
	$(CC) $(LDFLAGS) $(BUILD)/main.o $(BUILD)/shims.o -L$(LIBOGC_LIB) $(LIBS) -o $@

$(TARGET).dol: $(TARGET).elf
	$(ELF2DOL) $< $@

# Upload to a Wii running the Homebrew Channel (set WIILOAD=tcp:<ip>).
run: $(TARGET).dol
	$(WIILOAD) $(TARGET).dol

clean:
	rm -rf $(BUILD) $(TARGET).elf $(TARGET).dol
