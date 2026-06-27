// Shared runtime shim linked into every Embedded Swift Wii example.
//
// The Embedded Swift allocator (swift_slowAlloc) calls posix_memalign, which
// devkitPPC's newlib does not provide. Implement it in terms of memalign.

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
