// Runs demo.py with the threaded python main module (test_main.js) under node.
// The python stdlib and site-packages (numpy, regex, including their side
// modules) are copied from $PREFIX into the emscripten FS.
import fs from "node:fs";
import path from "node:path";
import createModule from "./test_main.js";

const LIB = "lib/python3.14";
const SKIP_DIRS = new Set(["__pycache__", "test", "tests", "idlelib", "tkinter", "turtledemo", "static"]);

function copyTree(Module, hostDir, fsDir) {
  Module.FS.mkdirTree(fsDir);
  for (const entry of fs.readdirSync(hostDir, { withFileTypes: true })) {
    const hostPath = path.join(hostDir, entry.name);
    const fsPath = path.posix.join(fsDir, entry.name);
    if (entry.isDirectory()) {
      if (!SKIP_DIRS.has(entry.name)) {
        copyTree(Module, hostPath, fsPath);
      }
    } else if (entry.isFile() && !entry.name.endsWith(".a")) {
      Module.FS.writeFile(fsPath, fs.readFileSync(hostPath));
    }
  }
}

const Module = await createModule({
  ENV: { PYTHONHOME: "/", PYTHONPATH: `/${LIB}:/${LIB}/site-packages` },
});
copyTree(Module, path.join(process.env.PREFIX, LIB), `/${LIB}`);

// python runs on its own pthread, this (main) thread stays in its event loop
const err = Module.ccall("start_python", "number", ["string"], [fs.readFileSync("demo.py", "utf8")]);
if (err !== 0) {
  throw new Error(`could not start the python thread (${err})`);
}
const timer = setInterval(() => {
  const ret = Module._python_status();
  if (ret === -1) {
    return;
  }
  clearInterval(timer);
  if (ret !== 0) {
    console.error(`demo.py failed (return code ${ret})`);
  }
  // the pool workers keep node alive
  process.exit(ret);
}, 50);
