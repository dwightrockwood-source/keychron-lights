# Keychron Lights – how it talks to the V1 Max

* Transport: QMK/VIA raw HID. Vendor 0x3434, HID usage page 0xFF60, usage 0x61,
  32-byte output reports, no report ID, keyboard answers with a 32-byte input report.
  - Cable: keyboard shows up as "Keychron V1 Max" PID 0x0913.
  - 2.4 GHz: "Keychron Link" PID 0xD030 exposes the same 0xFF60 interface.
* Commands used (and the ONLY ones the code can send – see `KeychronHID.Cmd`):
  - `01` get VIA protocol version (probe)
  - `08 03 <id>` get rgb_matrix value, `07 03 <id> <v..>` set value
    id 1 = brightness (0-255), 2 = effect (0 off, 1 solid … 22, 23 per-key, 24 mixed),
    3 = speed (0-255), 4 = color (hue, sat 0-255)
  - `09 03` save rgb_matrix settings to the keyboard (only after manual changes, never during Music Sync)
* Never sent: firmware/bootloader/DFU (0xAA), EEPROM reset, factory reset, keymap writes.

## Wireless test (Dec 10 2026)
* Keychron Link answered its own receiver query `B2` → `b2 01 34 34 00 00 01 …`
  (1 paired device, vid 0x3434, pid reported as 0x0000, status 1 = connected).
* VIA commands (`01`, `08 03 01`, `A0`, `A1`, `A2`) sent through the Link got **no answer**.
* Keychron's public QMK source (branches 2025q3, wls_2025q1, wireless_playground) only handles raw HID
  over 2.4 GHz when `WILRESS_RAW_ENABLE` is defined, and no V1 Max config defines it. Keychron Launcher
  talks to receiver-paired keyboards by sending plain VIA to the Link's 0xFF60 interface, so this only
  works with keyboard firmware that supports it.
* So: on current firmware, lighting changes need the USB-C cable (switch on Cable). The app keeps
  probing the Link every 10 s and will use it automatically if a future firmware enables it.

## Follow-up check (Dec 10 2026, 7:45 PM CST)
* Keyboard wireless-module firmware (Bluetooth/2.4G chip) = 0.2.2. Keychron says 0.2.0+ "supports VIA or
  Launcher in 2.4G mode ... only if both the keyboard QMK and Bluetooth firmware support them".
* Latest official V1 Max ANSI QMK firmware = 1.1.1 (Apr 30 2025); notes don't mention 2.4G Launcher.
* Keychron QMK branch 2025q3 (last commit Oct 30 2026), 101 boards: none define WILRESS_RAW_ENABLE, so the
  QMK side never handles settings commands coming over 2.4G. The Link reported the paired keyboard's PID as 0x0000.
* Bluetooth: the keyboard exposes only its typing interface over BLE (no 0xFF60), so no settings channel there either.
* Retest 7:46 PM CST, keyboard on 2.4G (Link PID 0xD031 this time): B2 -> `b2 01 34 34 13 09 01` (V1 Max 0x0913
  paired + connected). VIA 01 / A0 / 08 03 01 / 08 03 02 -> no reply on 0xFF60 or the 0x8C interface. App --selftest: no answer.
