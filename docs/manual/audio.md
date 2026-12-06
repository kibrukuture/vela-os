# Audio

Sound comes from an emulated HDA card, controlled through ALSA.

- The ISO rootfs carries `alsa-utils` and `alsa-ucm-conf`, and init loads
  `snd_hda_intel`.
- The VM runs an Intel HDA device (`-device intel-hda -device hda-output`)
  backed by QEMU's audio backend.
- At startup the desktop reads the persisted `volume` setting and applies it
  with `amixer sset Master <volume>% unmute`, then prints the mixer state.

Volume is part of the desktop settings (`vela-os/desktop/lib/settings.vela`,
default 40) and is edited by the settings app (`settings_app.vela`).

## Verifying

```sh
vela-os/vm/audio-test.sh   # boots with a sound card and checks the applied volume
```
