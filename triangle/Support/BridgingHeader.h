// C interop surface for the GX triangle example.

#pragma once

#include <stdint.h>
#include <stdlib.h>
#include <malloc.h>
#include <string.h>

#include <gccore.h>
#include <wiiuse/wpad.h>

static inline void *wii_mem_k0_to_k1(void *ptr) {
    return MEM_K0_TO_K1(ptr);
}

// Defined in Support/shims.c. Pointer accessors (Swift can't reference an
// incomplete-array extern directly).
void *wii_triangle_vertices(void);
void *wii_triangle_colors(void);
void wii_set_copy_filter(GXRModeObj *rmode);

// GX/CONF constants re-exported as int32_t so they import unambiguously; the
// Swift side casts to the u8/u16/u32 each GX call expects.
static const int32_t kGX_TRUE          = GX_TRUE;
static const int32_t kGX_CULL_NONE     = GX_CULL_NONE;
static const int32_t kGX_GM_1_0        = GX_GM_1_0;
static const int32_t kGX_PERSPECTIVE   = GX_PERSPECTIVE;
static const int32_t kGX_VA_POS        = GX_VA_POS;
static const int32_t kGX_VA_CLR0       = GX_VA_CLR0;
static const int32_t kGX_INDEX8        = GX_INDEX8;
static const int32_t kGX_VTXFMT0       = GX_VTXFMT0;
static const int32_t kGX_POS_XYZ       = GX_POS_XYZ;
static const int32_t kGX_S16           = GX_S16;
static const int32_t kGX_CLR_RGBA      = GX_CLR_RGBA;
static const int32_t kGX_RGBA8         = GX_RGBA8;
static const int32_t kGX_TEVSTAGE0     = GX_TEVSTAGE0;
static const int32_t kGX_TEXCOORDNULL  = GX_TEXCOORDNULL;
static const int32_t kGX_TEXMAP_NULL   = GX_TEXMAP_NULL;
static const int32_t kGX_COLOR0A0      = GX_COLOR0A0;
static const int32_t kGX_PASSCLR       = GX_PASSCLR;
static const int32_t kGX_PNMTX0        = GX_PNMTX0;
static const int32_t kGX_TRIANGLES     = GX_TRIANGLES;
static const int32_t kGX_LEQUAL        = GX_LEQUAL;
static const int32_t kGX_ENABLE        = GX_ENABLE;
static const int32_t kGX_DISABLE       = GX_DISABLE;
static const uint32_t kCONF_ASPECT_16_9 = CONF_ASPECT_16_9;
