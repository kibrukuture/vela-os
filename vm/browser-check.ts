/**
 * Asserts that a browser window appeared between two QEMU screendumps.
 *
 * Usage: bun vela-os/vm/browser-check.ts <before.ppm> <after.ppm>
 */
import { readFileSync } from "node:fs";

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

const [beforePath, afterPath] = process.argv.slice(2);
if (!beforePath || !afterPath) {
  console.error("usage: bun browser-check.ts <before.ppm> <after.ppm>");
  process.exit(2);
}

const before = readPpm(beforePath);
const after = readPpm(afterPath);
if (before.width !== after.width || before.height !== after.height) {
  console.error("screendump sizes differ");
  process.exit(1);
}

let changed = 0;
let bright = 0;
for (let y = 0; y < after.height; y += 2) {
  for (let x = 0; x < after.width; x += 2) {
    const value = pixel(after, x, y);
    if (pixel(before, x, y) !== value) changed += 1;
    const r = (value >> 16) & 0xff;
    const g = (value >> 8) & 0xff;
    const b = value & 0xff;
    if (r > 200 && g > 200 && b > 200) bright += 1;
  }
}

const checks: [string, boolean][] = [
  ["a window appeared", changed > 20000],
  ["the browser is bright", bright > 5000],
];

let failed = false;
for (const [name, ok] of checks) {
  console.log(`${ok ? "ok" : "FAIL"} - ${name}`);
  if (!ok) failed = true;
}
console.log(`${changed} sampled pixels changed, ${bright} bright`);
if (failed) process.exit(1);
