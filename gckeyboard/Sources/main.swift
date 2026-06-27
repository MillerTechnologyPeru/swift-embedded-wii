// GameCube keyboard example for Embedded Swift.
//
// libogc only ships a USB (Wii) keyboard API; the GameCube keyboard is what
// Dolphin emulates from the host keyboard (Controllers -> GameCube Controller
// -> "GameCube Keyboard"). This talks to it directly over the SI bus
// (see Support/shims.c) and echoes typed characters. HOME or ESC exits.

private var xfb: UnsafeMutableRawPointer!
private var rmode: UnsafeMutablePointer<GXRModeObj>!

// Map a GameCube key scancode to an ASCII byte, or -1 if not printable here.
private func gcAscii(_ code: UInt8) -> Int32 {
    switch code {
    case 0x10...0x29: return 0x61 + Int32(code) - 0x10  // a-z
    case 0x2A...0x32: return 0x31 + Int32(code) - 0x2A  // 1-9
    case 0x33:        return 0x30                        // 0
    case 0x34:        return 0x2D                        // -
    case 0x3C:        return 0x2C                        // ,
    case 0x3D:        return 0x2E                        // .
    case 0x59:        return 0x20                        // space
    case 0x61:        return 0x0A                        // Enter -> newline
    default:          return -1
    }
}

private let KEY_ESC: UInt8 = 0x4C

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
    wii_unbuffer_io()

    print("\u{1b}[2;0HGameCube keyboard demo")

    gckbd_init()

    // Find which SI channel has a GameCube keyboard.
    var kbChan: Int32 = 0
    var found = false
    for chan in Int32(0)...Int32(3) where gckbd_is_keyboard(chan) != 0 {
        kbChan = chan
        found = true
        print("GameCube keyboard detected on port \(chan + 1)")
        break
    }
    if !found {
        print("No GameCube keyboard found.")
        print("In Dolphin: Controllers -> Port 1 -> 'GameCube Keyboard'.")
        print("Polling port 1 anyway...")
    }
    print("Type away! (HOME or ESC to exit)")
    print("> ", terminator: "")

    var previous: [UInt8] = [0, 0, 0]
    var keys: [UInt8] = [0, 0, 0]

    while SYS_MainLoop() {
        if gckbd_poll(kbChan, &keys) == 0 {
            for k in keys where k != 0 {
                if k == KEY_ESC { WPAD_Shutdown(); return 0 }
                // Echo only newly pressed keys (not held-down repeats).
                if !previous.contains(k) {
                    let ascii = gcAscii(k)
                    if ascii >= 0 { _ = putchar(ascii) }
                }
            }
            previous = keys
        }

        WPAD_ScanPads()
        if (WPAD_ButtonsDown(0) & kWPAD_BUTTON_HOME) != 0 {
            break
        }
        VIDEO_WaitVSync()
    }

    WPAD_Shutdown()
    return 0
}
