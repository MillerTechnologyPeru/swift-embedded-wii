// Runtime shims required to link Embedded Swift against devkitPPC's newlib.
//
// The Embedded Swift allocator (swift_slowAlloc) calls posix_memalign, which
// newlib does not provide. Implement it in terms of memalign, which newlib does.

#include <errno.h>
#include <malloc.h>
#include <stdlib.h>

int posix_memalign(void **memptr, size_t alignment, size_t size) {
    void *p = memalign(alignment, size);
    if (p == NULL) {
        return ENOMEM;
    }
    *memptr = p;
    return 0;
}
