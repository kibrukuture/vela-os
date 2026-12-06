/**
 * Drives the running VM through QMP: take a screendump, click the Browser
 * dock entry, take another screendump, then quit QEMU.
 */
const socketPath = process.env.QMP_SOCKET ?? "/tmp/vela-qmp.sock";
const before = process.env.BEFORE ?? "/tmp/before.ppm";
const after = process.env.AFTER ?? "/tmp/after.ppm";

// Absolute tablet coordinates (0..0x7fff) for a 1280x800 display.
const clickX = Math.round((796 / 1280) * 0x7fff);
const clickY = Math.round((760 / 800) * 0x7fff);

await Bun.connect({
  unix: socketPath,
  socket: {
    data() {},
    open(socket) {
      const send = (command: object): void => {
        socket.write(`${JSON.stringify(command)}\n`);
      };
      const at = (delay: number, command: object): void => {
        setTimeout(() => send(command), delay);
      };
      send({ execute: "qmp_capabilities" });
      at(300, { execute: "screendump", arguments: { filename: before } });
      at(800, {
        execute: "input-send-event",
        arguments: {
          events: [
            { type: "abs", data: { axis: "x", value: clickX } },
            { type: "abs", data: { axis: "y", value: clickY } },
          ],
        },
      });
      at(1200, {
        execute: "input-send-event",
        arguments: { events: [{ type: "btn", data: { down: true, button: "left" } }] },
      });
      at(1500, {
        execute: "input-send-event",
        arguments: { events: [{ type: "btn", data: { down: false, button: "left" } }] },
      });
      at(30000, { execute: "screendump", arguments: { filename: after } });
      at(33000, { execute: "quit" });
    },
  },
});
await new Promise((resolve) => setTimeout(resolve, 34000));
