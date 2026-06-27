// Wii Remote example, ported to Embedded Swift from devices/wiimote.
//
// Brings up video + console, enables IR reporting, and each frame prints the
// IR pointer position/angle for up to four Wii Remotes. + toggles searching
// for additional remotes; HOME exits.
//
// Output uses Embedded Swift's print()/string interpolation, which routes to
// the libogc console via newlib's putchar.

private var xfb: UnsafeMutableRawPointer!
private var rmode: UnsafeMutablePointer<GXRModeObj>!
private var isSearching = false

@_cdecl("main")
func main() -> CInt {
    VIDEO_Init()

    rmode = VIDEO_GetPreferredMode(nil)
    xfb = wii_mem_k0_to_k1(SYS_AllocateFramebuffer(rmode))

    // Console, leaving a margin for TV overscan.
    CON_Init(xfb, 20, 20,
             CInt(rmode.pointee.fbWidth) - 20,
             CInt(rmode.pointee.xfbHeight) - 20,
             CInt(rmode.pointee.fbWidth) * kVI_DISPLAY_PIX_SZ)

    VIDEO_Configure(rmode)
    VIDEO_SetNextFramebuffer(xfb)
    VIDEO_ClearFrameBuffer(rmode, xfb, kCOLOR_BLACK)
    VIDEO_SetBlack(false)
    VIDEO_Flush()
    VIDEO_WaitVSync()
    if (rmode.pointee.viTVMode & kVI_NON_INTERLACE) != 0 {
        VIDEO_WaitVSync()
    }

    WPAD_Init()
    // Ask WPAD to report IR data for all channels.
    _ = WPAD_SetDataFormat(kWPAD_CHAN_ALL, kWPAD_FMT_BTNS_ACC_IR)

    print("\u{1b}[2;0H", terminator: "")
    print("Hello World!")
    print("Connect a wiimote by pressing a button")
    print("Or press the red sync button on the wii together with the wiimote!")
    print("to toggle searching for guest wiimotes, press +")
    print("to exit, press the home")

    while SYS_MainLoop() {
        // Reset the cursor to the 8th row each frame.
        print("\u{1b}[8;0H", terminator: "")

        WPAD_ScanPads()

        for chan in CInt(0)...CInt(3) {
            // Clear the line, then print this channel's status.
            print("\u{1b}[2K\r", terminator: "")
            guard let data = WPAD_Data(chan) else { continue }
            if data.pointee.data_present != 0 {
                let ir = data.pointee.ir
                print("wiimote \(chan): x -> \(ir.x) y-> \(ir.y) angle -> \(ir.angle)")
            } else {
                print("wiimote \(chan): Disconnected")
            }
        }

        let pressed = WPAD_ButtonsDown(0) | WPAD_ButtonsDown(1)
            | WPAD_ButtonsDown(2) | WPAD_ButtonsDown(3)

        if (pressed & kWPAD_BUTTON_HOME) != 0 {
            break
        }

        if (pressed & kWPAD_BUTTON_PLUS) != 0 {
            // Toggle searching for additional (guest) Wii Remotes.
            if isSearching {
                WPAD_StopSearch()
            } else {
                WPAD_Search()
            }
            isSearching.toggle()
        }

        VIDEO_WaitVSync()
    }

    WPAD_Shutdown()
    return 0
}
