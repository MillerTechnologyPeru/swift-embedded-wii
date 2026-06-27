// AES + SHA1 crypto example, ported to Embedded Swift from crypto.
//
// Uses the Wii's AES and SHA hardware engines to encrypt a buffer, hash it,
// decrypt it back, and hash again via the manual SHA context API, printing the
// computed and expected digests. HOME (or GameCube START) exits.

private let messageSize = 0x20000

private var xfb: UnsafeMutableRawPointer!
private var rmode: UnsafeMutablePointer<GXRModeObj>!

private let key: [UInt8] = [
    0x00, 0x01, 0x02, 0x03, 0x04, 0x05, 0x06, 0x07,
    0x08, 0x09, 0x0A, 0x0B, 0x0C, 0x0D, 0x0E, 0x0F,
]
private let initialIv: [UInt8] = [
    0x10, 0x11, 0x12, 0x13, 0x14, 0x15, 0x16, 0x17,
    0x18, 0x19, 0x2A, 0x2B, 0x2C, 0x2D, 0x2E, 0x2F,
]
private let expectedSha1: [UInt32] = [0x9E4E_E857, 0x2F05_68A6, 0x2067_43F4, 0x2BD6_2721]
private let expectedDecryptedSha1: [UInt32] = [0xB344_0B4A, 0xE59A_2FB4, 0x1A52_DEB8, 0x3763_4C70]

// Format a 32-bit word as eight uppercase hex digits. Built from a byte buffer
// to avoid String.count / grapheme breaking (whose Unicode tables aren't linked
// in this freestanding build).
private func hex8(_ v: UInt32) -> String {
    let digits: [UInt8] = Array("0123456789ABCDEF".utf8)
    var bytes = [UInt8](repeating: 0, count: 8)
    for i in 0..<8 {
        bytes[i] = digits[Int((v >> UInt32((7 - i) * 4)) & 0xF)]
    }
    return String(decoding: bytes, as: UTF8.self)
}

private func digest(_ p: UnsafePointer<UInt32>) -> String {
    "\(hex8(p[0]))\(hex8(p[1]))\(hex8(p[2]))\(hex8(p[3]))"
}

private func digest(_ a: [UInt32]) -> String {
    "\(hex8(a[0]))\(hex8(a[1]))\(hex8(a[2]))\(hex8(a[3]))"
}

// Wait for HOME / START forever (the C example never returns from here).
private func waitForInput() -> Never {
    while SYS_MainLoop() {
        WPAD_ScanPads()
        PAD_ScanPads()
        let pressed = WPAD_ButtonsDown(0)
        let gcPressed = PAD_ButtonsDown(0)
        if (pressed & kWPAD_BUTTON_HOME) != 0 || (gcPressed & kPAD_BUTTON_START) != 0 {
            exit(0)
        }
        VIDEO_WaitVSync()
    }
    exit(0)
}

@_cdecl("main")
func main() -> CInt {
    VIDEO_Init()
    WPAD_Init()
    PAD_Init()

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

    print("\u{1b}[2;0H", terminator: "")

    if AES_Init() < 0 {
        print("failed to init AES engine")
        waitForInput()
    }
    if SHA_Init() < 0 {
        print("failed to init SHA engine")
        waitForInput()
    }

    // The AES engine requires 32-byte-aligned data.
    let input = memalign(32, messageSize)!
    let buffer = memalign(32, messageSize)!
    let iv = memalign(32, initialIv.count)!

    memset(buffer, 0, messageSize)
    memcpy(iv, initialIv, initialIv.count)
    memset(input, 0xA5, messageSize)

    if AES_Encrypt(key, 0x10, iv, 0x10, input, buffer, UInt32(messageSize)) < 0 {
        print("failed to encrypt input")
        waitForInput()
    }

    let hash = memalign(32, 16)!.assumingMemoryBound(to: UInt32.self)
    if SHA_Calculate(buffer, UInt32(messageSize), hash) < 0 {
        print("failed to calculate hash")
        waitForInput()
    }
    print("calculated hash : \(digest(hash))")
    print("expected hash   : \(digest(expectedSha1))")

    // AES_Encrypt advanced the IV, so reset it before decrypting.
    memcpy(iv, initialIv, initialIv.count)
    if AES_Decrypt(key, 0x10, iv, 0x10, buffer, input, UInt32(messageSize)) < 0 {
        print("failed to decrypt input")
        waitForInput()
    }

    let words = input.assumingMemoryBound(to: UInt32.self)
    for i in 0..<(messageSize / 4) where words[i] != 0xA5A5_A5A5 {
        print("decrypted data isn't correct at \(i): \(hex8(words[i]))")
        waitForInput()
    }

    // Hash again, this time via the manual SHA context API.
    let context = memalign(32, MemoryLayout<sha_context>.stride)!
        .assumingMemoryBound(to: sha_context.self)
    if SHA_InitializeContext(context) < 0 {
        print("failed to setup sha1 context")
        waitForInput()
    }

    var offset = 0
    while offset < 0x400 {
        if SHA_Input(context, input + offset, 0x200) < 0 {
            print("failed to calculate hash")
            waitForInput()
        }
        offset += 0x200
    }
    if SHA_Finalize(context, input + offset, UInt32(messageSize - offset), hash) < 0 {
        print("failed to finalize hash")
        waitForInput()
    }

    DCFlushRange(hash, 16)
    print("decrypted hash  : \(digest(hash))")
    print("expected hash   : \(digest(expectedDecryptedSha1))")

    AES_Close()
    SHA_Close()
    waitForInput()
}
