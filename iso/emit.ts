/**
 * Compiles the Vela OS userspace to C files for the ISO build.
 *
 * Usage: bun vela-os/iso/emit.ts <output-dir>
 */
import { mkdirSync, readFileSync, writeFileSync } from "node:fs";
import { join } from "node:path";
import { compileFile } from "../../vela/src/cli";

const outDir = process.argv[2] ?? "/c";
const root = join(import.meta.dir, "..");

const programs: { name: string; file: string }[] = [
  { name: "vela-init", file: "userspace/init/main.vela" },
  { name: "vela-shell", file: "shell/apps/shell.vela" },
  { name: "vela-clock", file: "shell/apps/clock.vela" },
  { name: "vela-notes", file: "shell/apps/notes.vela" },
  { name: "vela-desktop", file: "desktop/apps/desktop.vela" },
  { name: "vela-update", file: "desktop/apps/update.vela" },
  { name: "echo", file: "coreutils/echo.vela" },
  { name: "cat", file: "coreutils/cat.vela" },
  { name: "true", file: "coreutils/true.vela" },
  { name: "false", file: "coreutils/false.vela" },
  { name: "sleep", file: "coreutils/sleep.vela" },
  { name: "env", file: "coreutils/env.vela" },
];

mkdirSync(outDir, { recursive: true });
for (const program of programs) {
  const result = compileFile(join(root, program.file));
  if (result.code === null) {
    console.error(`failed to compile ${program.file}`);
    for (const d of result.diagnostics) console.error(`  ${d.message}`);
    process.exit(1);
  }
  writeFileSync(join(outDir, `${program.name}.c`), result.code);
}
console.log(`emitted ${programs.length} C files to ${outDir}`);
