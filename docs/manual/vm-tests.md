# VM tests

Every test boots the ISO in QEMU with EDK2 EFI firmware and asserts real
behavior (screendumps, serial output or both). They need `qemu-system-aarch64`
(installed with brew when missing) and the ISO from `vela-os/iso/build.sh`.

| Script | Proves |
| --- | --- |
| `boot-test.sh` | the desktop session starts at 2 GB |
| `screenshot-test.sh` | menu bar, dock, wallpaper, windows and app content from a QEMU screendump |
| `input-test.sh` | injected keys switch workspaces (screendumps differ) |
| `browser-test.sh` | Chromium launches from the Browser dock entry at 2 GB |
| `apps-test.sh` | the app catalog entries exist and their apk packages resolve |
| `audio-test.sh` | the sound card exists and the settings volume is applied |
| `network-test.sh` | the guest gets a DHCP lease on the NAT NIC |
| `persistence-test.sh` | `/data` (home and settings) survives a reboot |
| `install-test.sh` | Vela OS installs to a disk and boots from it |
| `update-test.sh` | a staged update on the data disk is preferred at boot |
| `install-persist-test.sh` | runtime apk installs do not persist; `/data` does |

Screendumps are converted from QEMU's PPM format to PNG by `vm/screenshot.ts`,
and input is injected through QMP (`vm/qmp-drive.ts`).
