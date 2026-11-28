#ifndef GLM_TRAY_MIDI_CONTROL_H
#define GLM_TRAY_MIDI_CONTROL_H
#include <stdint.h>

/* GLM uses note and control-change messages. Never forward MIDI clocks,
   system traffic or synthesize a monitor level when a port (re)connects. */
static inline unsigned GLMControlMessages(uint8_t status, uint8_t key, uint8_t value,
                                          int repairSteps, uint8_t values[2]) {
    unsigned kind = status & 0xf0;
    if ((kind != 0x80 && kind != 0x90 && kind != 0xb0) || key > 127 || value > 127) return 0;
    values[0] = value;
    if (repairSteps && status == 0xb0 && (key == 21 || key == 22) && value == 127) {
        values[1] = 0;
        return 2;
    }
    return 1;
}
#endif
