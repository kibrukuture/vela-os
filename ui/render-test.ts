/**
 * Headless render tests for the Vela UI shim.
 *
 * Set EXAMPLES=a.vela,b.vela to run a subset.
 */
import { basename, join } from "node:path";
import { runExamples, type Example } from "./harness";

const root = import.meta.dir;
const out = process.env.OUT ?? "/out";

const all: Example[] = [
  { file: join(root, "examples", "basic.vela"), width: 320, height: 200 },
  { file: join(root, "examples", "widgets.vela"), width: 360, height: 240 },
];

const filter = process.env.EXAMPLES;
const examples = filter
  ? all.filter((example) => filter.split(",").includes(basename(example.file)))
  : all;
if (examples.length === 0) {
  console.error(`no matching examples for '${filter}'`);
  process.exit(1);
}

runExamples(examples, out);
