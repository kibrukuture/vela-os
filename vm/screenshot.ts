/**
 * Converts a QEMU screendump (PPM) to PNG and verifies that the Vela
 * desktop is on screen: non-blank pixels, the translucent menu bar, the
 * dock and the wallpaper.
 *
 * Usage: bun vela-os/vm/screenshot.ts <in.ppm> <out.png>
 */
import { readFileSync, writeFileSync } from "node:fs";
import { deflateSync } from "node:zlib";

interface Image {
  width: number;
  height: number;
  pixels: Buffer;
}

function readPpm(path: string): Image {
  const data = readFileSync(path);
  let offset = 0;
  const token = (): string => {
    while (offset < data.length && /\s/.test(String.fromCharCode(data[offset] ?? 0))) offset += 1;
    let out = "";
    while (offset < data.length && !/\s/.test(String.fromCharCode(data[offset] ?? 0))) {
      out += String.fromCharCode(data[offset] ?? 0);
      offset += 1;
    }
    return out;
  };
  const magic = token();
  if (magic !== "P6") throw new Error(`unsupported PPM: ${magic}`);
  const width = Number(token());
  const height = Number(token());
  const max = Number(token());
  if (max !== 255) throw new Error(`unsupported PPM max value: ${max}`);
  offset += 1;
  return { width, height, pixels: data.subarray(offset, offset + width * height * 3) };
}

function pixel(image: Image, x: number, y: number): number {
  const offset = (y * image.width + x) * 3;
  const p = image.pixels;
  return ((p[offset] ?? 0) << 16) | ((p[offset + 1] ?? 0) << 8) | (p[offset + 2] ?? 0);
}

function channel(color: number, shift: number): number {
  return Math.floor(color / 256 ** shift) % 256;
}

function mix(a: number, b: number, t: number): number {
  const part = (from: number, to: number): number => Math.floor(from + (to - from) * t);
  return (
    part(channel(a, 2), channel(b, 2)) * 65536 +
    part(channel(a, 1), channel(b, 1)) * 256 +
    part(channel(a, 0), channel(b, 0))
  );
}

function near(a: number, b: number, tolerance: number): boolean {
  return Math.abs(a - b) <= tolerance;
}

/** Whether row `y` contains a horizontal run of `color` at least `minLength` long. */
function hasRun(image: Image, y: number, color: number, minLength: number): boolean {
  let run = 0;
  for (let x = 0; x < image.width; x += 1) {
    if (pixel(image, x, y) === color) {
      run += 1;
      if (run >= minLength) return true;
    } else {
      run = 0;
    }
  }
  return false;
}

const CRC_TABLE = (() => {
  const table = new Uint32Array(256);
  for (let n = 0; n < 256; n += 1) {
    let c = n;
    for (let k = 0; k < 8; k += 1) c = c & 1 ? 0xedb88320 ^ (c >>> 1) : c >>> 1;
    table[n] = c >>> 0;
  }
  return table;
})();

function crc32(data: Buffer): number {
  let c = 0xffffffff;
  for (const byte of data) c = CRC_TABLE[(c ^ byte) & 0xff]! ^ (c >>> 8);
  return (c ^ 0xffffffff) >>> 0;
}

function chunk(type: string, payload: Buffer): Buffer {
  const length = Buffer.alloc(4);
  length.writeUInt32BE(payload.length, 0);
  const typeBuffer = Buffer.from(type, "ascii");
  const crc = Buffer.alloc(4);
  crc.writeUInt32BE(crc32(Buffer.concat([typeBuffer, payload])), 0);
  return Buffer.concat([length, typeBuffer, payload, crc]);
}

function toPng(image: Image): Buffer {
  const stride = image.width * 3;
  const raw = Buffer.alloc((stride + 1) * image.height);
  for (let y = 0; y < image.height; y += 1) {
    raw[y * (stride + 1)] = 0; // no filter
    image.pixels.copy(raw, y * (stride + 1) + 1, y * stride, (y + 1) * stride);
  }
  const ihdr = Buffer.alloc(13);
  ihdr.writeUInt32BE(image.width, 0);
  ihdr.writeUInt32BE(image.height, 4);
  ihdr[8] = 8; // bit depth
  ihdr[9] = 2; // RGB
  return Buffer.concat([
    Buffer.from([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a]),
    chunk("IHDR", ihdr),
    chunk("IDAT", deflateSync(raw)),
    chunk("IEND", Buffer.alloc(0)),
  ]);
}

const [ppmPath, pngPath] = process.argv.slice(2);
if (!ppmPath || !pngPath) {
  console.error("usage: bun screenshot.ts <in.ppm> <out.png>");
  process.exit(2);
}

const image = readPpm(ppmPath);
writeFileSync(pngPath, toPng(image));

// The desktop is a 720x480 window at the top-left of the GPU output.
const menuBar = mix(0xA8C8FF, 0xFFFFFF, 200 / 255); // wallpaper under the bar
const colors = new Set<number>();
let nonBlack = 0;
for (let y = 0; y < image.height; y += 2) {
  for (let x = 0; x < image.width; x += 2) {
    const value = pixel(image, x, y);
    colors.add(value);
    if (value !== 0) nonBlack += 1;
  }
}

const checks: [string, boolean][] = [
  ["image is non-blank", colors.size >= 20 && nonBlack > 1000],
  ["menu bar is translucent over the wallpaper", near(pixel(image, 640, 12), menuBar, 2)],
  ["dock is drawn", hasRun(image, 786, 0xFFFFFF, 100)],
  ["wallpaper reaches its bottom color", pixel(image, 10, 795) === 0xE8F0FF],
  ["desktop fills the display", pixel(image, 1279, 799) === 0xE8F0FF],
  ["terminal window title bar", pixel(image, 200, 54) === 0xC7C7CC],
  ["editor window title bar", pixel(image, 600, 54) === 0xE8E8E8],
  ["terminal app content", pixel(image, 200, 120) === 0x1E1E1E],
  ["calculator app content", pixel(image, 43, 291) === 0x2C2C2E],
  ["editor app content", pixel(image, 700, 200) === 0xFFFFFF],
];

let failed = false;
for (const [name, ok] of checks) {
  console.log(`${ok ? "ok" : "FAIL"} - ${name}`);
  if (!ok) failed = true;
}
console.log(`screenshot ${image.width}x${image.height}, ${colors.size} colors -> ${pngPath}`);
if (failed) process.exit(1);
