// C interop surface for the AES/SHA crypto example.

#pragma once

#include <stdint.h>
#include <stdlib.h>
#include <malloc.h>
#include <string.h>

#include <gccore.h>
#include <ogc/console.h>
#include <ogc/aes.h>
#include <ogc/sha.h>
#include <ogc/pad.h>
#include <wiiuse/wpad.h>

static inline void *wii_mem_k0_to_k1(void *ptr) {
    return MEM_K0_TO_K1(ptr);
}

static const uint32_t kWPAD_BUTTON_HOME  = WPAD_BUTTON_HOME;
static const uint16_t kPAD_BUTTON_START  = PAD_BUTTON_START;
static const uint32_t kVI_NON_INTERLACE  = VI_NON_INTERLACE;
static const int32_t  kVI_DISPLAY_PIX_SZ = VI_DISPLAY_PIX_SZ;
