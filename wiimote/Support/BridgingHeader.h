// C interop surface for the Wii Remote example.

#pragma once

#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>

#include <gccore.h>
#include <ogc/console.h>
#include <ogc/color.h>
#include <wiiuse/wpad.h>

// Function-like macro -> callable shim.
static inline void *wii_mem_k0_to_k1(void *ptr) {
    return MEM_K0_TO_K1(ptr);
}

// Typed re-exports of the macro/enum constants we use.
static const uint32_t kWPAD_BUTTON_HOME     = WPAD_BUTTON_HOME;
static const uint32_t kWPAD_BUTTON_PLUS     = WPAD_BUTTON_PLUS;
static const int32_t  kWPAD_CHAN_ALL        = WPAD_CHAN_ALL;
static const int32_t  kWPAD_FMT_BTNS_ACC_IR = WPAD_FMT_BTNS_ACC_IR;
static const uint32_t kVI_NON_INTERLACE     = VI_NON_INTERLACE;
static const int32_t  kVI_DISPLAY_PIX_SZ    = VI_DISPLAY_PIX_SZ;
static const uint32_t kCOLOR_BLACK          = COLOR_BLACK;
