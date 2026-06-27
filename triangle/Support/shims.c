// C shims for the GX triangle example.

#include <gccore.h>

// Vertex and colour arrays must be 32-byte aligned for GX's DMA (GX_SetArray).
s16 triangle_vertices[] ATTRIBUTE_ALIGN(32) = {
     0,  15, 0,
   -15, -15, 0,
    15, -15, 0,
};

u8 triangle_colors[] ATTRIBUTE_ALIGN(32) = {
    255,   0,   0, 255,   // red
      0, 255,   0, 255,   // green
      0,   0, 255, 255,   // blue
};

void *wii_triangle_vertices(void) { return triangle_vertices; }
void *wii_triangle_colors(void) { return triangle_colors; }

// GX_SetCopyFilter takes the rmode's 2-D sample-pattern and vfilter arrays,
// which are awkward to pass from Swift; wrap the call in C.
void wii_set_copy_filter(GXRModeObj *rmode) {
    GX_SetCopyFilter(rmode->aa, rmode->sample_pattern, GX_TRUE, rmode->vfilter);
}
