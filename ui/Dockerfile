FROM oven/bun:1-alpine
USER root
RUN apk add --no-cache \
      binutils \
      clang \
      font-dejavu \
      sdl2-dev \
      sdl2_image-dev \
      sdl2_ttf-dev
# Alpine ships libgcc_s.so.1 without the linker symlink.
RUN ln -sf libgcc_s.so.1 /usr/lib/libgcc_s.so
COPY vela/ /vela/
COPY vela-os/ /vela-os/
ENTRYPOINT ["bun", "/vela-os/ui/render-test.ts"]
