// GX "triangle" example, ported to Embedded Swift from graphics/gx/triangle
// (originally the acube demo by tkcne). Draws a coloured triangle in 3D using
// the Wii's GX hardware. HOME exits.
//
// libogc matrices (Mtx = f32[3][4], Mtx44 = f32[4][4]) decay to a pointer to a
// row of four floats, so we model them in Swift as buffers of (Float×4) rows
// and pass the base pointer straight to the gu*/GX matrix calls.

typealias MtxRow = (Float, Float, Float, Float)

private let FIFO_SIZE: UInt32 = 256 * 1024

private var frameBuffer: UnsafeMutableRawPointer!
private var readyForCopy: UInt8 = 0

// Post-retrace callback: copy the EFB to the external framebuffer once a frame
// has been drawn. A C function pointer, so it may only touch globals.
private let copyBuffers: @convention(c) (UInt32) -> Void = { _ in
    if readyForCopy == UInt8(kGX_TRUE) {
        GX_SetZMode(UInt8(kGX_TRUE), UInt8(kGX_LEQUAL), UInt8(kGX_TRUE))
        GX_SetColorUpdate(UInt8(kGX_TRUE))
        GX_CopyDisp(frameBuffer, UInt8(kGX_TRUE))
        GX_Flush()
        readyForCopy = 0
    }
}

@_cdecl("main")
func main() -> CInt {
    var background = GXColor(r: 0, g: 0, b: 0, a: 255)

    VIDEO_Init()
    WPAD_Init()

    let screenMode = VIDEO_GetPreferredMode(nil)!
    frameBuffer = wii_mem_k0_to_k1(SYS_AllocateFramebuffer(screenMode))

    VIDEO_Configure(screenMode)
    VIDEO_SetNextFramebuffer(frameBuffer)
    VIDEO_SetPostRetraceCallback(copyBuffers)
    VIDEO_SetBlack(false)
    VIDEO_Flush()

    let fifo = wii_mem_k0_to_k1(memalign(32, Int(FIFO_SIZE)))
    memset(fifo, 0, Int(FIFO_SIZE))

    GX_Init(fifo, FIFO_SIZE)
    GX_SetCopyClear(background, 0x00FF_FFFF)

    let fbWidth = Float(screenMode.pointee.fbWidth)
    let efbHeight = Float(screenMode.pointee.efbHeight)
    GX_SetViewport(0, 0, fbWidth, efbHeight, 0, 1)
    _ = GX_SetDispCopyYScale(Float(screenMode.pointee.xfbHeight) / efbHeight)
    GX_SetScissor(0, 0, UInt32(screenMode.pointee.fbWidth), UInt32(screenMode.pointee.efbHeight))
    GX_SetDispCopySrc(0, 0, screenMode.pointee.fbWidth, screenMode.pointee.efbHeight)
    GX_SetDispCopyDst(screenMode.pointee.fbWidth, screenMode.pointee.xfbHeight)
    wii_set_copy_filter(screenMode)
    GX_SetFieldMode(screenMode.pointee.field_rendering,
                    (screenMode.pointee.viHeight == 2 * screenMode.pointee.xfbHeight)
                        ? UInt8(kGX_ENABLE) : UInt8(kGX_DISABLE))

    GX_SetCullMode(UInt8(kGX_CULL_NONE))
    GX_CopyDisp(frameBuffer, UInt8(kGX_TRUE))
    GX_SetDispCopyGamma(UInt8(kGX_GM_1_0))

    var camera = guVector(x: 0, y: 0, z: 0)
    var up = guVector(x: 0, y: 1, z: 0)
    var look = guVector(x: 0, y: 0, z: -1)

    let view = UnsafeMutablePointer<MtxRow>.allocate(capacity: 3)       // Mtx
    let modelView = UnsafeMutablePointer<MtxRow>.allocate(capacity: 3)  // Mtx
    let projection = UnsafeMutablePointer<MtxRow>.allocate(capacity: 4) // Mtx44

    let aspect: Float = (CONF_GetAspectRatio() == kCONF_ASPECT_16_9) ? 16.0 / 9.0 : 4.0 / 3.0
    guPerspective(projection, 60, aspect, 10.0, 300.0)
    GX_LoadProjectionMtx(projection, UInt8(kGX_PERSPECTIVE))

    GX_ClearVtxDesc()
    GX_SetVtxDesc(UInt8(kGX_VA_POS), UInt8(kGX_INDEX8))
    GX_SetVtxDesc(UInt8(kGX_VA_CLR0), UInt8(kGX_INDEX8))
    GX_SetVtxAttrFmt(UInt8(kGX_VTXFMT0), UInt32(kGX_VA_POS), UInt32(kGX_POS_XYZ), UInt32(kGX_S16), 0)
    GX_SetVtxAttrFmt(UInt8(kGX_VTXFMT0), UInt32(kGX_VA_CLR0), UInt32(kGX_CLR_RGBA), UInt32(kGX_RGBA8), 0)
    GX_SetArray(UInt32(kGX_VA_POS), wii_triangle_vertices(), UInt8(3 * MemoryLayout<Int16>.stride))
    GX_SetArray(UInt32(kGX_VA_CLR0), wii_triangle_colors(), UInt8(4 * MemoryLayout<UInt8>.stride))
    GX_SetNumChans(1)
    GX_SetNumTexGens(0)
    GX_SetTevOrder(UInt8(kGX_TEVSTAGE0), UInt8(kGX_TEXCOORDNULL), UInt32(kGX_TEXMAP_NULL), UInt8(kGX_COLOR0A0))
    GX_SetTevOp(UInt8(kGX_TEVSTAGE0), UInt8(kGX_PASSCLR))

    // Draw the triangle with the current view matrix loaded.
    func updateScreen() {
        // guMtx* are macro aliases to paired-single variants the Clang importer
        // can't surface; call the portable c_guMtx* functions directly.
        c_guMtxIdentity(modelView)
        c_guMtxTransApply(modelView, modelView, 0.0, 0.0, -50.0)
        c_guMtxConcat(view, modelView, modelView)
        GX_LoadPosMtxImm(modelView, UInt32(kGX_PNMTX0))

        GX_Begin(UInt8(kGX_TRIANGLES), UInt8(kGX_VTXFMT0), 3)
        GX_Position1x8(0); GX_Color1x8(0)
        GX_Position1x8(1); GX_Color1x8(1)
        GX_Position1x8(2); GX_Color1x8(2)
        GX_End()

        GX_DrawDone()
        readyForCopy = UInt8(kGX_TRUE)
        VIDEO_WaitVSync()
    }

    while SYS_MainLoop() {
        guLookAt(view, &camera, &up, &look)
        GX_SetViewport(0, 0, fbWidth, efbHeight, 0, 1)
        GX_InvVtxCache()
        GX_InvalidateTexAll()
        updateScreen()

        WPAD_ScanPads()
        if (WPAD_ButtonsDown(0) & UInt32(WPAD_BUTTON_HOME)) != 0 {
            exit(0)
        }
    }
    return 0
}
