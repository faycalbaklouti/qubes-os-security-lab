// Stand-ins for the native and third-party modules that database/index.ts imports,
// so that the unmodified file runs under bun.
import { Database as BunDatabase } from "bun:sqlite";
import { createHash } from "node:crypto";

class Statement {
  constructor(private readonly stmt: ReturnType<BunDatabase["prepare"]>) {}
  run(...args: unknown[]) {
    return this.stmt.run(...(args as never[]));
  }
  get(...args: unknown[]) {
    return this.stmt.get(...(args as never[])) ?? undefined;
  }
  all(...args: unknown[]) {
    return this.stmt.all(...(args as never[]));
  }
}

class Database {
  private readonly db: BunDatabase;
  constructor(path: string) {
    // strict: named parameters are bound without their @ prefix, as in better-sqlite3
    this.db = new BunDatabase(path, { strict: true });
  }
  pragma(text: string) {
    return this.db.run(`PRAGMA ${text}`);
  }
  exec(sql: string) {
    this.db.run(sql);
  }
  prepare(sql: string) {
    return new Statement(this.db.prepare(sql));
  }
  transaction<T extends (...args: never[]) => unknown>(fn: T) {
    return this.db.transaction(fn);
  }
  close() {
    this.db.close();
  }
}

let sequence = 0n;
class Snowflake {
  constructor(_epoch: Date) {}
  generate({ timestamp }: { timestamp: number }) {
    sequence += 1n;
    return BigInt(timestamp) * 4096n + (sequence % 4096n);
  }
}

const blake = {
  blake2sHex: (blob: string) => createHash("sha256").update(blob).digest("hex"),
};

// types.ts builds its zod schemas on import, which the checks do not use
const zodStub: any = new Proxy(function () {}, {
  get: () => zodStub,
  apply: () => zodStub,
});

export function install() {
  (globalThis as any).__RENDERER_ONLY__ = false;
  Bun.plugin({
    name: "harness-shims",
    setup(build) {
      build.module("better-sqlite3", () => ({
        exports: { default: Database },
        loader: "object",
      }));
      build.module("@sapphire/snowflake", () => ({
        exports: { Snowflake },
        loader: "object",
      }));
      build.module("zod", () => ({
        exports: { z: zodStub },
        loader: "object",
      }));
      build.module("blakejs", () => ({
        exports: { default: blake },
        loader: "object",
      }));
    },
  });
}
