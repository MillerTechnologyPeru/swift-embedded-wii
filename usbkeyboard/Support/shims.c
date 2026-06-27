// C shims for the USB keyboard example.

#include <stdio.h>

// newlib's `stdout`/`stdin` are macros (not importable into Swift), and stdout
// is buffered, so single characters echoed with putchar() don't appear until a
// newline flushes them. Make I/O unbuffered so each keystroke shows at once.
void wii_unbuffer_io(void) {
    setvbuf(stdout, NULL, _IONBF, 0);
    setvbuf(stdin, NULL, _IONBF, 0);
}
