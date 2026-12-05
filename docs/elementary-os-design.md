# How elementary OS is built

Research notes gathered on 2026-12-05, before designing Vela OS. Elementary OS
is the reference for the *product experience* only: Vela OS is not a 1:1 clone,
and it uses Linux (Alpine-based userspace) rather than Ubuntu.

## Summary

elementary OS is an Ubuntu LTS derivative with its own desktop environment
(Pantheon), its own applications, its own installer, and its own image build
system. It is not a reskinned Ubuntu: the elementary team builds images from
their own metapackage seeds and maintains the desktop, apps and installer
themselves.

## Base system

- elementary OS tracks **Ubuntu LTS** releases and inherits the Ubuntu package
  base, kernel and hardware support, plus roughly five years of security
  updates for the underlying packages.
- Known base mappings:

  | elementary OS | Ubuntu base |
  | --- | --- |
  | 5.0 Juno | 18.04 LTS |
  | 6.0 Odin | 20.04 LTS |
  | 7.0 Horus | 22.04 LTS |
  | 8.0 Circe | 24.04 LTS |

  The mapping table comes from a secondary summary; the LTS-tracking behavior
  itself is stated by Wikipedia and the ArchWiki.
- Point releases pull newer kernels and graphics stacks through Ubuntu's
  hardware enablement mechanism.

## Desktop environment: Pantheon

Pantheon is elementary's own desktop environment, written mainly in
**Vala** with **GTK** and **Granite** (their GTK companion library). Unlike
GNOME Shell it is not one monolithic program; it is a set of cooperating
processes:

| Component | Role |
| --- | --- |
| Gala | Window manager and compositor, built on Mutter/libmutter |
| Wingpanel | Top panel with indicators |
| Slingshot | Application launcher inside the panel |
| Plank / Dock | Dock and app switcher |
| Switchboard | System settings |
| Pantheon Greeter | Login screen, based on LightDM |
| AppCenter | Curated app store (Flatpak in recent releases) |
| Pantheon apps | Files, Code, Terminal, Mail, Calendar, Music, Photos, … |

elementary OS 8 ("Circe") also ships a Wayland-based session with app
permission prompts, per secondary sources; Gala remains the compositor.

The desktop is built on the GNOME software stack (GTK, GLib/GObject/GIO,
Clutter, Cairo, GVfs, Tracker) but is a separate code base from GNOME Shell.

## Image build

- The current build system lives in [elementary/os](https://github.com/elementary/os):
  **mkosi** configurations (`mkosi.conf`, `mkosi.images/`), an
  `assemble-iso.sh`, a `Justfile`, and repo/seed definitions.
- Runtime dependencies for a local build: **podman**, **just**, **zstd**,
  **systemd**. `just genkey` then `just do-daily` (or `do-release`) produces a
  bootable `.iso`; the docs report 2h+ and ~90 GB for a full release build.
- Historically elementary used Debian `live-build` (the upstream version, not
  the Ubuntu fork) to assemble ISO images; the current mkosi setup supersedes
  that approach.
- elementary describes its images as built from metapackage seeds, "just like
  Debian", rather than remixing an Ubuntu disk image.

## Installer

- [elementary/installer](https://github.com/elementary/installer) is a
  GTK4/Vala application, built with Meson, using libadwaita, Granite,
  json-glib and **distinst** (the Pop!_OS installation backend).
- It is split into two binaries: the unprivileged GUI
  (`io.elementary.installer`) and a root daemon
  (`io.elementary.installer-daemon`) that performs disk operations over DBus.
  That privilege separation is the key design idea.
- The installer handles language/keyboard, demo vs. install mode,
  partitioning, encryption, drivers, installation and post-install setup.
- The live session boots to the Pantheon greeter and installer from the ISO.

## What Vela OS takes from this

1. **Reuse a mature base.** elementary OS gets its kernel and drivers from
   Ubuntu. Vela OS gets its kernel and system packages from Alpine (Linux),
   and adds a Vela userspace on top.
2. **Small cooperating services, not one monolith.** Pantheon is many
   processes; Vela OS ships an init/service supervisor and separate services.
3. **One language across the userland.** elementary uses Vala everywhere;
   Vela OS aims to write its userspace, shell helpers and apps in Vela.
4. **Privilege separation.** The installer daemon pattern maps directly onto
   the Vela supervisor: privileged service management behind a small API.
5. **Containerized, reproducible image builds.** elementary builds with
   podman/mkosi; Vela OS builds its Alpine-based ISO inside Docker with a
   documented, scriptable pipeline.
6. **Wayland first.** The Vela shell will run on a Wayland compositor from the
   Alpine base, with Vela apps as Wayland clients, mirroring elementary's move
   to Wayland sessions.
7. **Keep an installer out of scope initially.** The first Vela OS milestone is
   a bootable ISO; a graphical installer can follow the elementary two-process
   model later.

## Sources

- Wikipedia, [elementary OS](https://en.wikipedia.org/wiki/Elementary_OS)
- ArchWiki, [Pantheon](https://wiki.archlinux.org/title/Pantheon)
- elementary blog, [Busting Major Myths Around elementary OS](https://blog.elementary.io/busting-major-myths-around-elementary-os)
- GitHub, [elementary/os](https://github.com/elementary/os) (mkosi build system)
- GitHub, [elementary/installer](https://github.com/elementary/installer)
- DeepWiki, [elementary/installer overview](https://deepwiki.com/elementary/installer/1-overview)
- elementary docs, [Installation](https://elementary.io/docs/installation)
- webiano.digital, [elementary OS knowledge base](https://webiano.digital/knowledge-base/linux/linux-fundamentals/elementary-os/)
  (release-to-Ubuntu mapping; secondary)
- FOSS Linux, [Pantheon Desktop guide](https://www.fosslinux.com/4652/pantheon-everything-you-need-to-know-about-the-elementary-os-desktop.htm)
  (Wayland session; secondary)
