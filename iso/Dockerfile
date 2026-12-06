# Builds a bootable Vela OS ISO on Alpine.
#
# Stage 1 (Bun on Alpine) compiles the Vela userspace to C.
# Stage 2 (Alpine) installs the kernel and boot tools, builds an Alpine
# rootfs with the Vela userspace as PID 1, and assembles the ISO with GRUB.

FROM oven/bun:1-alpine AS vela-builder
USER root
COPY vela/ /vela/
COPY vela-os/ /vela-os/
RUN bun /vela-os/iso/emit.ts /c

FROM alpine:3.25
# --no-scripts: GRUB's post-install trigger cannot probe the container's
# overlay filesystem, and we build the initramfs ourselves.
RUN apk add --no-cache --no-scripts \
      clang \
      cpio \
      dosfstools \
      grub \
      grub-efi \
      gzip \
      linux-lts \
      mtools \
      squashfs-tools \
      xorriso
# clang needs the system linker, which the clang package does not pull in.
RUN apk add --no-cache --no-scripts binutils
# Alpine ships libgcc_s.so.1 without the linker symlink.
RUN ln -sf libgcc_s.so.1 /usr/lib/libgcc_s.so
# SDL2 development files for the Vela desktop.
RUN apk add --no-cache --no-scripts sdl2-dev sdl2_ttf-dev sdl2_image-dev
# Static busybox for the small initramfs.
RUN apk add --no-cache --no-scripts busybox-static
COPY --from=vela-builder /c /c
COPY vela-os/ /vela-os/
ENTRYPOINT ["sh", "/vela-os/iso/mkiso.sh"]
