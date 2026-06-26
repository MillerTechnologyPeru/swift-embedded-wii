// Hello World for the Nintendo Wii, written in Embedded Swift.
//
// This is a direct port of the devkitPro/libogc C template found in the
// wii-examples "templates/makefile/application" project. It brings up the
// video system, initialises a text console, prints "Hello World!", and then
// loops until the player presses the HOME button on the first Wii Remote.
//
// All of the heavy lifting is done by libogc, which we reach through C interop
// (see Support/BridgingHeader.h). The Swift here is intentionally a thin,
// readable mirror of the original C.

// The video mode reported by the system (matches the user's Wii menu setting).
private var rmode: UnsafeMutablePointer<GXRModeObj>!

// The external framebuffer (xfb) we render the console into.
private var xfb: UnsafeMutableRawPointer!

@_cdecl("main")
func main() -> CInt {
    // Initialise the video system.
    VIDEO_Init()

    // Initialise the attached controllers (Wii Remotes).
    WPAD_Init()

    // Obtain the preferred video mode from the system.
    rmode = VIDEO_GetPreferredMode(nil)

    // Allocate the framebuffer in the uncached memory region.
    xfb = wii_mem_k0_to_k1(SYS_AllocateFramebuffer(rmode))

    // Initialise the console, required for printf-style output. (libogc exposes
    // this as the macro `console_init`, which aliases CON_Init; we call CON_Init
    // directly since Swift does not import function-aliasing macros.)
    CON_Init(xfb, 20, 20,
             CInt(rmode.pointee.fbWidth),
             CInt(rmode.pointee.xfbHeight),
             CInt(rmode.pointee.fbWidth) * kVI_DISPLAY_PIX_SZ)

    // Set up the video registers with the chosen mode.
    VIDEO_Configure(rmode)

    // Tell the video hardware where our display memory is, and show it.
    VIDEO_SetNextFramebuffer(xfb)
    VIDEO_SetBlack(false)
    VIDEO_Flush()

    // Wait for the video setup to complete.
    VIDEO_WaitVSync()
    if (rmode.pointee.viTVMode & kVI_NON_INTERLACE) != 0 {
        VIDEO_WaitVSync()
    }

    // Position the cursor at row 2, column 0 (VT terminal escape code), then
    // greet the world.
    wii_print("\u{1b}[2;0H")
    wii_print("Hello World!\n")

    while SYS_MainLoop() {
        // Read the latest controller state each frame.
        WPAD_ScanPads()

        // Buttons pressed this frame (one-shot until released).
        let pressed = WPAD_ButtonsDown(0)

        // Return to the launcher when HOME is pressed.
        if (pressed & kWPAD_BUTTON_HOME) != 0 {
            exit(0)
        }

        // Wait for the next frame.
        VIDEO_WaitVSync()
    }

    return 0
}
