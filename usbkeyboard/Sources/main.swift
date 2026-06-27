// USB keyboard "basic stdin" example, ported to Embedded Swift from
// devices/usbkeyboard/basic_stdin.
//
// Initialises a USB keyboard, echoes typed characters to the console via
// getchar()/putchar(), and exits on the keyboard's ESC key or the Wii Remote
// HOME button.

private var xfb: UnsafeMutableRawPointer!
private var rmode: UnsafeMutablePointer<GXRModeObj>!
private var quitapp = false

// Keyboard key-press callback (C function pointer; ESC requests quit).
private let keyPress: @convention(c) (CChar) -> Void = { sym in
    if sym == 0x1b {
        quitapp = true
    }
}

@_cdecl("main")
func main() -> CInt {
    VIDEO_Init()
    WPAD_Init()

    rmode = VIDEO_GetPreferredMode(nil)
    xfb = wii_mem_k0_to_k1(SYS_AllocateFramebuffer(rmode))

    CON_Init(xfb, 20, 20,
             CInt(rmode.pointee.fbWidth),
             CInt(rmode.pointee.xfbHeight),
             CInt(rmode.pointee.fbWidth) * kVI_DISPLAY_PIX_SZ)

    VIDEO_Configure(rmode)
    VIDEO_SetNextFramebuffer(xfb)
    VIDEO_SetBlack(false)
    VIDEO_Flush()
    VIDEO_WaitVSync()
    if (rmode.pointee.viTVMode & kVI_NON_INTERLACE) != 0 {
        VIDEO_WaitVSync()
    }

    // Echo each keystroke immediately (stdout is otherwise buffered).
    wii_unbuffer_io()

    print("\u{1b}[2;0HHello World!")
    if KEYBOARD_Init(keyPress) == 0 {
        print("keyboard initialised")
    } else {
        print("keyboard NOT initialised - is a USB keyboard attached?")
    }

    repeat {
        WPAD_ScanPads()
        let pressed = WPAD_ButtonsDown(0)

        // Echo any keyboard input.
        let key = getchar()
        if key != kEOF {
            if key > 31 {
                _ = putchar(key)        // printable
            } else if key == 13 {
                _ = putchar(10)         // Enter -> newline
            }
        }

        if (pressed & kWPAD_BUTTON_HOME) != 0 {
            quitapp = true
        }

        VIDEO_WaitVSync()
    } while !quitapp && SYS_MainLoop()

    return 0
}
