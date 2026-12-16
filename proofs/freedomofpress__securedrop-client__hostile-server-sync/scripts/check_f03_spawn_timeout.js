// Same formula as app/src/main/timeouts.ts getRealisticTimeout(); then the
// spawn() timeout option as proxyStreamRequestInner passes it.
const { spawn } = require("child_process");
const t = (size, floor = 25000) => Math.ceil((size / 50000.0) * 1.5 * 1000) + floor;
console.log("runtime", typeof Bun !== "undefined" ? "bun " + Bun.version : "node " + process.version);
for (const size of [-1000000000, 1e12]) console.log("size", size, "-> timeout_ms", t(size));
try { spawn("true", [], { timeout: t(-1000000000) }); console.log("negative: no throw"); }
catch (e) { console.log("negative: threw", e.code, e.message); }
process.on("warning", (w) => console.log("warning:", w.name, w.message));
const t0 = Date.now();
const c = spawn("sleep", ["5"], { timeout: t(1e12) });
c.on("exit", (code, sig) => console.log("huge: child exit code=" + code + " signal=" + sig + " after_ms=" + (Date.now() - t0)));
