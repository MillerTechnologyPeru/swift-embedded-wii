# Shared build rules for the Embedded Swift Wii examples.
#
# A per-example Makefile sets TARGET (and optionally EXTRA_LIBS), then includes
# this file:
#
#   TARGET := wiimote
#   EXTRA_LIBS := -lfat
#   include ../../common.mk
#
# Layout per example:
#   Sources/main.swift        the Swift port
#   Support/BridgingHeader.h  libogc headers + shims for this example
#   Support/shims.c           optional C shims (e.g. variadic printf wrappers)
#
# Override SWIFTC to point at a toolchain with the PowerPC swiftcc patch and the
# powerpc-none-none-eabi embedded stdlib, e.g.
#   make SWIFTC=/path/to/build/swift-macosx-arm64/bin/swiftc

#---------------------------------------------------------------------------------
# Toolchain
#---------------------------------------------------------------------------------
DEVKITPRO       ?= /opt/devkitpro
DEVKITPPC       ?= $(DEVKITPRO)/devkitPPC
LIBOGC          := $(DEVKITPRO)/libogc
LIBOGC_INC      := $(LIBOGC)/include
LIBOGC_LIB      := $(LIBOGC)/lib/wii

SWIFT_TOOLCHAIN ?= $(HOME)/Library/Developer/Toolchains/swift-latest.xctoolchain
SWIFTC          ?= $(SWIFT_TOOLCHAIN)/usr/bin/swiftc

PREFIX          := $(DEVKITPPC)/bin/powerpc-eabi-
CC              := $(PREFIX)gcc
ELF2DOL         := $(DEVKITPRO)/tools/bin/elf2dol
WIILOAD         := $(DEVKITPRO)/tools/bin/wiiload

# Path to this common.mk's directory, so we can find the shared runtime shim.
COMMON_DIR      := $(dir $(lastword $(MAKEFILE_LIST)))

#---------------------------------------------------------------------------------
# Project knobs (set by the including Makefile)
#---------------------------------------------------------------------------------
BUILD           := build
EXTRA_LIBS      ?=
BRIDGING_HEADER := Support/BridgingHeader.h

MACHDEP         := -DGEKKO -mrvl -mcpu=750 -meabi -mhard-float

SWIFT_FLAGS     := \
	-target powerpc-none-none-eabi \
	-enable-experimental-feature Embedded \
	-wmo -Osize -parse-as-library \
	-import-objc-header $(BRIDGING_HEADER) \
	-Xcc -DGEKKO -Xcc -DHW_RVL \
	-Xcc -I$(LIBOGC_INC) \
	-Xcc -I$(DEVKITPPC)/powerpc-eabi/include

LDFLAGS         := -g $(MACHDEP) -Wl,-Map,$(BUILD)/$(TARGET).map
LIBS            := $(EXTRA_LIBS) -lwiiuse -lbte -logc -lm

# Always link the shared runtime shim (posix_memalign for the Embedded Swift
# allocator). Plus any per-example Support/shims.c.
RUNTIME_SRC     := $(COMMON_DIR)common/runtime.c
EXAMPLE_SHIM    := $(wildcard Support/shims.c)
SHIM_OBJS       := $(BUILD)/runtime.o $(EXAMPLE_SHIM:Support/%.c=$(BUILD)/%.o)

#---------------------------------------------------------------------------------
# Rules
#---------------------------------------------------------------------------------
.PHONY: all run clean
all: $(TARGET).dol

$(BUILD):
	@mkdir -p $@

$(BUILD)/main.o: Sources/main.swift $(BRIDGING_HEADER) | $(BUILD)
	$(SWIFTC) $(SWIFT_FLAGS) -c Sources/main.swift -o $@

$(BUILD)/runtime.o: $(RUNTIME_SRC) | $(BUILD)
	$(CC) $(MACHDEP) -O2 -I$(LIBOGC_INC) -c $< -o $@

$(BUILD)/%.o: Support/%.c | $(BUILD)
	$(CC) $(MACHDEP) -O2 -I$(LIBOGC_INC) -c $< -o $@

$(TARGET).elf: $(BUILD)/main.o $(SHIM_OBJS)
	$(CC) $(LDFLAGS) $(BUILD)/main.o $(SHIM_OBJS) -L$(LIBOGC_LIB) $(LIBS) -o $@

$(TARGET).dol: $(TARGET).elf
	$(ELF2DOL) $< $@

run: $(TARGET).dol
	$(WIILOAD) $(TARGET).dol

clean:
	rm -rf $(BUILD) $(TARGET).elf $(TARGET).dol
