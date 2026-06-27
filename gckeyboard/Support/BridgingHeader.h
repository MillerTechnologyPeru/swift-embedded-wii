// C interop surface for the GameCube keyboard example.

#pragma once

#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>

#include <gccore.h>
#include <ogc/console.h>
#include <ogc/si.h>
#include <wiiuse/wpad.h>

static inline void *wii_mem_k0_to_k1(void *ptr) {
    return MEM_K0_TO_K1(ptr);
}

// Make stdout unbuffered so echoed keystrokes appear immediately.
static inline void wii_unbuffer_io(void) {
    setvbuf(stdout, NULL, _IONBF, 0);
}

// GameCube keyboard SI driver (Support/shims.c).
void gckbd_init(void);
uint32_t gckbd_type(int32_t chan);
int gckbd_is_keyboard(int32_t chan);
int gckbd_poll(int32_t chan, uint8_t keys[3]);

static const uint32_t kWPAD_BUTTON_HOME  = WPAD_BUTTON_HOME;
static const uint32_t kVI_NON_INTERLACE  = VI_NON_INTERLACE;
static const int32_t  kVI_DISPLAY_PIX_SZ = VI_DISPLAY_PIX_SZ;
static const uint32_t kSI_GC_KEYBOARD    = SI_GC_KEYBOARD;
