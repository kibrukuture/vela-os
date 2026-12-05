/**
 * Shared headless render harness: compiles a Vela example with clang, runs it
 * with the SDL dummy video driver, and validates the PNG it saved.
 */
import { execFileSync } from "node:child_process";
import { existsSync, mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { basename, join } from "node:path";
import { compileFile } from "../../vela/src/cli";

export interface Example {
  file: string;
  width: number;
  height: number;
}

/** clang on Alpine does not always find the GCC runtime on its own. */
function gccLibraryDir(): string | null {
  try {
    const found = execFileSync(
      "sh",
      ["-c", 'dirname "$(find /usr/lib/gcc -name crtbeginS.o 2>/dev/null | head -n 1)"'],
      { encoding: "utf8" },
    ).trim();
    return found && found !== "." ? found : null;
  } catch {
    return null;
  }
}

function validatePng(pngPath: string, width: number, height: number): void {
  if (!existsSync(pngPath)) {
    console.error(`missing ${pngPath}`);
    process.exit(1);
  }
  const png = readFileSync(pngPath);
  const signature = [0x89, 0x50, 0x4e, 0x47];
  if (!signature.every((byte, i) => png[i] === byte)) {
    console.error(`${pngPath} is not a PNG`);
    process.exit(1);
  }
  const actualWidth = png.readUInt32BE(16);
  const actualHeight = png.readUInt32BE(20);
  if (actualWidth !== width || actualHeight !== height) {
    console.error(`unexpected PNG size ${actualWidth}x${actualHeight} in ${pngPath}`);
    process.exit(1);
  }
  if (png.length < 1000) {
    console.error(`${pngPath} looks empty (${png.length} bytes)`);
    process.exit(1);
  }
  console.log(`PNG OK: ${pngPath} ${actualWidth}x${actualHeight}, ${png.length} bytes`);
}

export function runExamples(examples: Example[], outDir: string): void {
  const gccDir = gccLibraryDir();
  for (const example of examples) {
    const compiled = compileFile(example.file);
    if (compiled.code === null) {
      for (const d of compiled.diagnostics) {
        console.error(`${d.span?.line}:${d.span?.column} ${d.message}`);
      }
      process.exit(1);
    }

    const dir = mkdtempSync(join(tmpdir(), "vela-ui-"));
    try {
      const cPath = join(dir, "main.c");
      const binPath = join(dir, "app");
      writeFileSync(cPath, compiled.code);
      const flags = ["-O2", "-o", binPath, cPath, "-lSDL2", "-lSDL2_ttf", "-lSDL2_image", "-lm"];
      if (gccDir) flags.push(`-B${gccDir}`, `-L${gccDir}`);
      execFileSync("clang", flags, { stdio: "inherit" });
      const output = execFileSync(binPath, [], {
        encoding: "utf8",
        env: { ...process.env, SDL_VIDEODRIVER: "dummy" },
      });
      process.stdout.write(output);
    } finally {
      rmSync(dir, { recursive: true, force: true });
    }

    const name = basename(example.file).replace(/\.vela$/, "");
    validatePng(join(outDir, `${name}.png`), example.width, example.height);
  }
}
