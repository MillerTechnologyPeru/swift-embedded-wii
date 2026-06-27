// GameCube keyboard support via the libogc SI (Serial Interface) bus.
//
// libogc has no high-level GC keyboard API, so we talk to the device directly:
// the GameCube keyboard answers SI command 0x54 (CMD_DIRECT_KB) with 8 bytes:
//   [0]   = poll counter (0-15)
//   [4,5,6] = up to three currently-held GC key scancodes (0 = none)
//   [7]   = checksum (key0 ^ key1 ^ key2 ^ counter)
// (Format per Dolphin's SI_DeviceKeyboard; Dolphin emulates this device.)

#include <string.h>
#include <gccore.h>
#include <ogc/si.h>
#include <ogc/pad.h>

static vu32 s_transferDone;

static void si_callback(s32 chan, u32 ret) {
    (void)chan;
    (void)ret;
    s_transferDone = 1;
}

// Bring up the SI subsystem and probe attached devices.
void gckbd_init(void) {
    PAD_Init();
}

// Raw SI device type on a channel (compare against SI_GC_KEYBOARD).
u32 gckbd_type(s32 chan) {
    return SI_GetType(chan);
}

int gckbd_is_keyboard(s32 chan) {
    return SI_GetType(chan) == SI_GC_KEYBOARD;
}

// Poll the keyboard on `chan`, filling keys[0..2] with the held scancodes.
// Returns 0 on success, -1 if the SI bus was busy / no response.
int gckbd_poll(s32 chan, u8 keys[3]) {
    static u8 cmd[32] ATTRIBUTE_ALIGN(32);
    static u8 resp[32] ATTRIBUTE_ALIGN(32);

    cmd[0] = 0x54;  // CMD_DIRECT_KB
    cmd[1] = 0x00;
    cmd[2] = 0x00;

    s_transferDone = 0;
    if (SI_Transfer(chan, cmd, 3, resp, 8, si_callback, 0) == 0) {
        return -1;  // SI busy
    }

    u32 timeout = 0;
    while (!s_transferDone && ++timeout < 2000000) {
    }
    if (!s_transferDone) {
        return -1;
    }

    keys[0] = resp[4];
    keys[1] = resp[5];
    keys[2] = resp[6];
    return 0;
}
