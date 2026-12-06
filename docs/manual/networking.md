# Networking and Wi-Fi

The kernel and firmware own the drivers; Vela OS owns the configuration.

## Wired

`dhcpcd` runs on `eth0` at boot. The QEMU VM exposes only a NAT wired NIC, so
this is what the VM tests use (`vela-os/vm/network-test.sh`).

## Wi-Fi

`linux-firmware` and `iwd` are installed. When the kernel exposes `wlan0`,
init starts `iwd` and requests DHCP on it. The Vela network app drives the
`iwctl` CLI:

```
vela-os/desktop/lib/network_app.vela   iwctl command building and output parsing
vela-os/desktop/tests/network_app_test.vela
```

It lists networks (`iwctl station wlan0 get-networks`, parsed from the aligned
table), connects with `iwctl station wlan0 connect <ssid> --passphrase <psk>`,
reads state from `iwctl station wlan0 show`, and handles `eth0` through
`dhcpcd -q eth0` and `ip -4 addr show`.

The 802.11 driver is never reimplemented in Vela: Wi-Fi is tested on real
hardware or with a USB adapter passed through to the VM.

## Verifying

```sh
vela-os/vm/network-test.sh
bun run vela/src/cli.ts run vela-os/desktop/tests/network_app_test.vela
```
