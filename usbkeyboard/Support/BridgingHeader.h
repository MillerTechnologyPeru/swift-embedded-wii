// C interop surface for the USB keyboard (basic stdin) example.

#pragma once

#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <unistd.h>

#include <gccore.h>
#include <ogc/console.h>
#include <wiikeyboard/keyboard.h>
#include <wiiuse/wpad.h>

static inline void *wii_mem_k0_to_k1(void *ptr) {
    return MEM_K0_TO_K1(ptr);
}

// Defined in Support/shims.c.
void wii_unbuffer_io(void);

static const uint32_t kWPAD_BUTTON_HOME  = WPAD_BUTTON_HOME;
static const uint32_t kVI_NON_INTERLACE  = VI_NON_INTERLACE;
static const int32_t  kVI_DISPLAY_PIX_SZ = VI_DISPLAY_PIX_SZ;
static const int32_t  kEOF               = EOF;
