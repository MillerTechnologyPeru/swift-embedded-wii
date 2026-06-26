// C interop surface for the Embedded Swift Wii hello world.
//
// Swift imports the symbols declared here (and transitively from the libogc
// headers) directly. A few pieces of libogc are exposed only as function-like
// macros, which the Clang importer cannot turn into callable Swift functions,
// so we wrap them as `static inline` shims. We also re-export the handful of
// object-like macro constants we use, with explicit types, so the Swift side
// is unambiguous.

#pragma once

#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>

#include <gccore.h>
#include <ogc/console.h>
#include <wiiuse/wpad.h>

// MEM_K0_TO_K1 is a function-like macro that maps a cached address into the
// uncached memory window. Wrap it so Swift can call it.
static inline void *wii_mem_k0_to_k1(void *ptr) {
    return MEM_K0_TO_K1(ptr);
}

// Print a NUL-terminated string to the console. This avoids calling the C
// variadic printf directly from Swift.
static inline void wii_print(const char *text) {
    printf("%s", text);
}

// Object-like macro constants, re-exported with explicit types.
static const uint32_t kWPAD_BUTTON_HOME  = WPAD_BUTTON_HOME;
static const int32_t  kVI_DISPLAY_PIX_SZ = VI_DISPLAY_PIX_SZ;
static const uint32_t kVI_NON_INTERLACE  = VI_NON_INTERLACE;
