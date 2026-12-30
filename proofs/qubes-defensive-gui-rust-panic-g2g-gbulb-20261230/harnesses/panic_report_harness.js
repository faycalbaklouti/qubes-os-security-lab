// Checks of the page of panic_report: src/panic_report.js and src/pako_inflate.min.js
// run in a vm context with a small stand-in for the DOM, and the Pages job of
// .gitlab-ci.yml run in a scratch copy. Needs only node.
//
//   REPO_DIR=/path/to/panic_report node panic_report_harness.js
"use strict";
const fs = require("fs");
const os = require("os");
const path = require("path");
const vm = require("vm");
const zlib = require("zlib");
const { spawnSync } = require("child_process");

const REPO = process.env.REPO_DIR;
if (!REPO) {
    console.error("set REPO_DIR to a checkout of panic_report");
    process.exit(2);
}
const PAKO = fs.readFileSync(path.join(REPO, "src/pako_inflate.min.js"), "utf8");
const PAGE = fs.readFileSync(path.join(REPO, "src/panic_report.js"), "utf8");

// ---- stand-in for the DOM: text nodes and elements with children
class Node_ {
    constructor(name) { this.name = name; this.children = []; this.innerHTML = ""; }
    appendChild(c) { this.children.push(c); return c; }
    get text() { return this.innerHTML.replace(/<[^>]*>/g, "") + this.children.map((c) => c.text).join(""); }
}
class Text_ { constructor(t) { this.t = t; } get text() { return this.t; } }

// A Uint8Array that counts the writes outside of its range
let outOfRange = 0;
class CountingUint8Array {
    constructor(n) {
        const a = new Uint8Array(n);
        return new Proxy(a, {
            get(target, key) {
                const v = Reflect.get(target, key, target);
                return typeof v === "function" ? v.bind(target) : v;
            },
            set(target, key, value) {
                if (typeof key === "string" && /^\d+$/.test(key) && Number(key) >= target.length) outOfRange++;
                target[key] = value;
                return true;
            },
        });
    }
}

// Load the page for the given URL fragment or query. Returns what it did.
function load(fragment, query = "", Uint8Array_ = Uint8Array) {
    const main = new Node_("div");
    const sandbox = {
        document: {
            getElementById: () => main,
            createElement: (n) => new Node_(n),
            createTextNode: (t) => new Text_(t),
        },
        window: { location: { search: query, hash: fragment } },
        URLSearchParams, TextDecoder, TextEncoder, BigInt, console,
        Uint8Array: Uint8Array_,
    };
    // pako runs with the real typed arrays and the page gets the library as a global
    const pakoCtx = vm.createContext({});
    vm.runInContext(PAKO, pakoCtx, { filename: "pako_inflate.min.js" });
    sandbox.pako = vm.runInContext("pako", pakoCtx);
    const ctx = vm.createContext(sandbox);
    const globalsBefore = new Set(Object.keys(sandbox));
    outOfRange = 0;
    let thrown = null;
    try {
        vm.runInContext(PAGE, ctx, { filename: "panic_report.js" });
    } catch (e) {
        thrown = e;
    }
    const added = Object.keys(sandbox).filter((k) => !globalsBefore.has(k));
    const rows = main.children.map((c) => c.text);
    const pre = main.children.filter((c) => c.name === "pre").map((c) => c.text);
    return { thrown, rows, pre, added, main, ctx };
}

// ---- reference encoders (the Linux drm_panic QR payload)
function encode_fido2(bytes) {
    // 7 bytes become 17 digits, the last k bytes the number of digits of [0,3,5,8,10,13,15,17][k]
    const digits = [0, 3, 5, 8, 10, 13, 15, 17];
    let out = "";
    for (let i = 0; i < bytes.length; i += 7) {
        const chunk = bytes.subarray(i, i + 7);
        let n = 0n;
        for (let j = chunk.length - 1; j >= 0; j--) n = n * 256n + BigInt(chunk[j]);
        out += n.toString().padStart(digits[chunk.length], "0");
    }
    return out;
}
function encode_legacy(bytes) {
    let bits = "";
    for (const b of bytes) bits += b.toString(2).padStart(8, "0");
    let out = "";
    let i = 0;
    for (; i + 13 <= bits.length; i += 13) out += parseInt(bits.slice(i, i + 13), 2).toString().padStart(4, "0");
    const rest = bits.length - i;
    if (rest > 0) {
        const [n, nbits] = rest <= 4 ? [1, 4] : rest <= 7 ? [2, 7] : rest <= 10 ? [3, 10] : [4, 13];
        out += parseInt(bits.slice(i).padEnd(nbits, "0"), 2).toString().padStart(n, "0");
    }
    return out;
}
const fragment = (z, key = "z") => `#a=x86_64&v=6.14.0&d=Qubes&${key}=${z}`;

// ---- checks
let failures = 0;
function check(name, fn) {
    try {
        fn();
        console.log(`ok   ${name}`);
    } catch (e) {
        failures++;
        console.log(`FAIL ${name}`);
        console.log("     " + String(e && e.message || e).split("\n")[0]);
    }
}
function assert(cond, msg) { if (!cond) throw new Error(msg); }
function ran(r) { if (r.thrown) throw new Error(`the page threw ${r.thrown.name}: ${r.thrown.message}`); return r; }

check("a small log is decoded", () => {
    const r = ran(load(fragment(encode_fido2(zlib.deflateSync(Buffer.from("hello panic\n"))))));
    assert(r.pre.length === 1 && r.pre[0] === "hello panic\n", `shown ${JSON.stringify(r.pre)}`);
    assert(r.rows.some((t) => t.startsWith("Arch: x86_64")), "the Arch line is missing");
});

check("a legacy log is decoded", () => {
    // The legacy decoder is not changed, but it only restores byte counts where the
    // last group of digits fits, so use a log whose compressed size is one of those.
    const probe = ran(load("", ""));
    let found = null;
    for (let i = 1; i < 400 && !found; i++) {
        const text = `legacy kernel log line ${i}\n`.repeat(3);
        const z = zlib.deflateSync(Buffer.from(text));
        if (Buffer.from(probe.ctx.numbers_to_data(encode_legacy(z))).equals(z)) found = { text, z };
    }
    assert(found, "no sample that the legacy decoder restores");
    const r = ran(load(fragment(encode_legacy(found.z), "zl")));
    assert(r.pre.length === 1 && r.pre[0] === found.text, "the legacy log differs");
});

check("a 216 KiB log from a QR code is shown", () => {
    const text = "[    1.234567] kernel panic: not syncing: example\n".repeat(4700); // about 216 KB
    const z = zlib.deflateSync(Buffer.from(text));
    assert(z.length < 2900, `the test data does not fit in a QR code: ${z.length} bytes`);
    const r = ran(load(fragment(encode_fido2(z))));
    assert(r.pre.length === 1 && r.pre[0].length === text.length, "the log was not shown whole");
});

check("non-ASCII text is decoded as UTF-8", () => {
    const text = "Qubes OS \u2014 panic caf\u00e9 \u65e5\u672c\u8a9e \ud83d\ude00\n";
    const r = ran(load(fragment(encode_fido2(zlib.deflateSync(Buffer.from(text, "utf8"))))));
    assert(r.pre[0] === text, `shown ${JSON.stringify(r.pre[0])}`);
});

check("a UTF-8 sequence split between output chunks is kept", () => {
    // pako hands the output over in chunks of 64 KiB, so put a 3 byte character on the border
    const text = "a".repeat(65535) + "\u20ac" + "b".repeat(100);
    const r = ran(load(fragment(encode_fido2(zlib.deflateSync(Buffer.from(text, "utf8"))))));
    assert(r.pre[0] === text, "the character at the chunk border was damaged");
});

check("a decompression bomb gets an error and no log", () => {
    const z = zlib.deflateSync(Buffer.alloc(64 * 1024 * 1024), { level: 9 });
    const r = ran(load(fragment(encode_fido2(z))));
    assert(r.pre.length === 0, "a log was shown");
    assert(r.rows.some((t) => t.startsWith("Error: ")), `no error shown: ${JSON.stringify(r.rows)}`);
});

check("a log that is not zlib data gets an error", () => {
    const r = ran(load(fragment(encode_fido2(Buffer.from("this is not zlib data")))));
    assert(r.pre.length === 0 && r.rows.some((t) => t.startsWith("Error: ")), "no error shown");
});

check("numbers_to_data2 writes only inside the array", () => {
    // run the page without data and call its decoder with the array that counts
    const r = ran(load("", "", CountingUint8Array));
    for (const len of [1, 2, 3, 4, 5, 6, 8, 13, 20]) {
        const data = Buffer.from(Array.from({ length: len }, (_, i) => i * 37 + 11));
        outOfRange = 0;
        const decoded = r.ctx.numbers_to_data2(encode_fido2(data));
        assert(Buffer.from(Array.from(decoded)).equals(data), `wrong bytes for ${len} bytes`);
        assert(outOfRange === 0, `${outOfRange} writes outside the array for ${len} bytes`);
    }
});

for (const bad of ["not-a-number", "0x10", "-5", "1e5", "12 34", "99999999999999999999.5"]) {
    check(`input ${JSON.stringify(bad)} gets an error and no exception`, () => {
        const r = ran(load(fragment(encodeURIComponent(bad))));
        assert(r.pre.length === 0, "a log was shown");
        assert(r.rows.some((t) => t.startsWith("Error: ")), `no error shown: ${JSON.stringify(r.rows)}`);
    });
}
check("a bad legacy input gets an error and no exception", () => {
    const r = ran(load(fragment("12ab", "zl")));
    assert(r.rows.some((t) => t.startsWith("Error: ")), `no error shown: ${JSON.stringify(r.rows)}`);
});

check("the page creates no global variable", () => {
    const r = ran(load(fragment(encode_fido2(zlib.deflateSync(Buffer.from("x\n"))))));
    const leaked = r.added.filter((k) => ["div", "n", "uncompressed", "text", "kmsg", "data"].includes(k));
    assert(leaked.length === 0, `leaked: ${leaked.join(", ")}`);
});

check("GitLab Pages job copies the page", () => {
    const ci = fs.readFileSync(path.join(REPO, ".gitlab-ci.yml"), "utf8");
    const script = ci.split("\n").filter((l) => /^\s+- /.test(l) && !/public$/.test(l)).map((l) => l.replace(/^\s+- /, ""));
    assert(script.length >= 1, "no script lines found");
    const dir = fs.mkdtempSync(path.join(process.env.VERIFY_TMP || os.tmpdir(), "pr-ci-"));
    try {
        const work = path.join(dir, "repo");
        fs.mkdirSync(work);
        const cp = spawnSync("cp", ["-a", ...["docs", "src", "panic_report"].map((f) => path.join(REPO, f)), work]);
        assert(cp.status === 0, "cannot copy the checkout");
        const run = spawnSync("bash", ["-e", "-c", script.join("\n")], { cwd: work, encoding: "utf8" });
        assert(run.status === 0, `the job fails: ${run.stderr.trim()}`);
        for (const f of ["index.html", "panic_report.js", "pako_inflate.min.js"]) {
            const p = path.join(work, "public/panic_report", f);
            assert(fs.existsSync(p) && fs.lstatSync(p).isFile(), `public/panic_report/${f} is not a file`);
        }
    } finally {
        fs.rmSync(dir, { recursive: true, force: true });
    }
});

console.log(failures === 0 ? "all checks passed" : `${failures} checks failed`);
process.exit(failures === 0 ? 0 : 1);
