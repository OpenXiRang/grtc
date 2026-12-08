# grtc

QEMU `google,goldfish-rtc` 64-bit nanosecond timer and alarm controller.

## Registers

| Offset | Name | Description |
| :---: | :---: | :---: |
| 0x00 | `time_low` | Lower 32 bits of 64-bit time (read latches `time_high`) |
| 0x04 | `time_high` | Latched upper 32 bits of 64-bit time |
| 0x08 | `alarm_low` | Alarm compare lower 32 bits |
| 0x0C | `alarm_high` | Alarm compare upper 32 bits (arms alarm) |
| 0x10 | `irq_enabled` | Interrupt enable (`bit 0`) |
| 0x14 | `clear_alarm` | Write any value to disarm alarm |
| 0x18 | `alarm_status` | `1` while alarm armed |
| 0x1C | `clear_interrupt` | Write any value to clear pending IRQ |

