import { spawn, type ChildProcessByStdio } from "node:child_process";
import fs from "node:fs";
import os from "node:os";
import path from "node:path";
import type { Readable, Writable } from "node:stream";

const HOP_REQ = new Set([
  "connection", "keep-alive", "proxy-authenticate", "proxy-authorization",
  "te", "trailers", "transfer-encoding", "upgrade", "host", "http2-settings",
  "x-gw-zstd", "content-length",
]);
const HOP_RES = new Set([
  "connection", "keep-alive", "proxy-authenticate", "proxy-authorization",
  "te", "trailers", "transfer-encoding", "upgrade", "http2-settings",
]);

export interface MuxServerOptions {
  port?: number;
  hostname?: string;
  maxInflight?: number;
  maxIdleSockets?: number;
  idleSocketTimeoutSec?: number;
  connectCmd?: string[];
  upstreamUrl?: string;
  sockPath?: string;
}

class Semaphore {
  private active = 0;
  private limitVal: number;
  private waiters: Array<{ resolve: () => void; reject: (err: Error) => void; signal?: AbortSignal; onAbort?: () => void }> = [];

  constructor(limit: number) {
    this.limitVal = limit;
  }

  get limit() { return this.limitVal; }
  get inFlight() { return this.active; }
  get queued() { return this.waiters.length; }

  setLimit(nextLimit: number) {
    this.limitVal = Math.max(1, Math.floor(nextLimit));
    while (this.active < this.limitVal && this.waiters.length > 0) {
      const next = this.waiters.shift()!;
      if (next.signal && next.onAbort) next.signal.removeEventListener("abort", next.onAbort);
      if (next.signal?.aborted) continue;
      this.active++;
      next.resolve();
    }
  }

  acquire(signal?: AbortSignal): Promise<void> {
    if (signal?.aborted) return Promise.reject(new Error("aborted while queued"));
    if (this.active < this.limitVal) {
      this.active++;
      return Promise.resolve();
    }
    return new Promise((resolve, reject) => {
      const entry: { resolve: () => void; reject: (err: Error) => void; signal?: AbortSignal; onAbort?: () => void } = {
        resolve, reject, signal,
      };
      if (signal) {
        entry.onAbort = () => {
          const idx = this.waiters.indexOf(entry);
          if (idx >= 0) {
            this.waiters.splice(idx, 1);
            reject(new Error("aborted while queued"));
          }
        };
        signal.addEventListener("abort", entry.onAbort, { once: true });
      }
      this.waiters.push(entry);
    });
  }

  release() {
    if (this.active <= this.limitVal) {
      while (this.waiters.length > 0) {
        const next = this.waiters.shift()!;
        if (next.signal && next.onAbort) next.signal.removeEventListener("abort", next.onAbort);
        if (next.signal?.aborted) continue;
        next.resolve();
        return;
      }
    }
    if (this.active > 0) this.active--;
  }
}

interface BridgeSocketData {
  proc: ChildProcessByStdio<Writable, Readable, null>;
  pendingOut: Uint8Array[];
  closed: boolean;
}

function startConnectBridge(sockPath: string, connectCmd: string[], stats: Record<string, number>) {
  try { fs.unlinkSync(sockPath); } catch {}
  const [bin, ...args] = connectCmd;
  const listener = Bun.listen<BridgeSocketData>({
    unix: sockPath,
    socket: {
      open(sock) {
        stats.vchansSpawned++;
        stats.vchansActive++;
        const proc = spawn(bin!, args, { env: process.env, stdio: ["pipe", "pipe", "ignore"] });
        const data: BridgeSocketData = { proc, pendingOut: [], closed: false };
        sock.data = data;

        const finish = () => {
          if (!data.closed) {
            data.closed = true;
            stats.vchansActive = Math.max(0, stats.vchansActive - 1);
            try { sock.end(); } catch {}
          }
        };

        proc.on("error", finish);
        proc.on("close", finish);
        proc.stdin.on("error", () => {});
        proc.stdout.on("error", finish);

        proc.stdout.on("data", (chunk: Buffer) => {
          if (data.closed || chunk.byteLength === 0) return;
          const bytes = new Uint8Array(chunk.buffer, chunk.byteOffset, chunk.byteLength);
          if (data.pendingOut.length > 0) {
            data.pendingOut.push(bytes);
            proc.stdout.pause();
            return;
          }
          const wrote = sock.write(bytes);
          if (wrote < bytes.byteLength) {
            data.pendingOut.push(bytes.subarray(wrote));
            proc.stdout.pause();
          }
        });

        proc.stdout.on("end", () => {
          if (!data.closed && data.pendingOut.length === 0) {
            try { sock.end(); } catch {}
          }
        });
      },
      drain(sock) {
        const d = sock.data;
        if (!d || d.closed) return;
        while (d.pendingOut.length > 0) {
          const head = d.pendingOut[0]!;
          const wrote = sock.write(head);
          if (wrote < head.byteLength) {
            d.pendingOut[0] = head.subarray(wrote);
            return;
          }
          d.pendingOut.shift();
        }
        if (d.proc.stdout.readableEnded) {
          try { sock.end(); } catch {}
        } else {
          d.proc.stdout.resume();
        }
      },
      data(sock, chunk) {
        const d = sock.data;
        if (!d || d.closed || d.proc.stdin.destroyed || !d.proc.stdin.writable) return;
        try {
          d.proc.stdin.write(chunk);
        } catch {
          try { sock.end(); } catch {}
        }
      },
      close(sock) {
        const d = sock.data;
        if (!d) return;
        if (!d.closed) {
          d.closed = true;
          stats.vchansActive = Math.max(0, stats.vchansActive - 1);
        }
        try { d.proc.stdin.end(); } catch {}
        try { d.proc.kill(); } catch {}
      },
      error(sock) {
        const d = sock.data;
        if (!d) return;
        if (!d.closed) {
          d.closed = true;
          stats.vchansActive = Math.max(0, stats.vchansActive - 1);
        }
        try { d.proc.kill(); } catch {}
      },
    },
  });
  return {
    stop() {
      listener.stop(true);
      try { fs.unlinkSync(sockPath); } catch {}
    },
  };
}

export function createMuxServer(opts: MuxServerOptions = {}) {
  const port = opts.port ?? Number(process.env.GW_MUX_PORT ?? "4002");
  const hostname = opts.hostname ?? "127.0.0.1";
  const maxInflight = opts.maxInflight ?? Number(process.env.GW_MAX_INFLIGHT ?? "96");
  const maxIdleSockets = opts.maxIdleSockets ?? maxInflight;
  const idleSocketTimeoutSec = opts.idleSocketTimeoutSec ?? 120;
  const connectCmd = opts.connectCmd ?? ["qrexec-client-vm", "", "qubes.ConnectTCP+4001"];
  const sockPath = opts.sockPath ?? path.join(os.tmpdir(), `gw-mux-connecttcp-${process.pid}-${Date.now()}.sock`);
  const upstreamUrl = opts.upstreamUrl;

  const stats = {
    startedAt: Date.now(),
    requests: 0,
    zstdRequests: 0,
    bytesWireIn: 0,
    bytesRawIn: 0,
    retries: 0,
    orgSuspendedRetries: 0,
    errors: 0,
    aborted: 0,
    vchansSpawned: 0,
    vchansActive: 0,
  };

  const bridge = upstreamUrl ? null : startConnectBridge(sockPath, connectCmd, stats);
  const session = new Bun.FetchSession({
    keepAlive: { idleTimeout: idleSocketTimeoutSec, maxIdleSockets },
  });
  const sem = new Semaphore(maxInflight);

  const server = Bun.serve({
    hostname,
    port,
    http2: true,
    idleTimeout: 0,
    async fetch(req) {
      const url = new URL(req.url);
      if (url.pathname === "/_mux/stats") {
        return Response.json({
          ...stats,
          inFlight: sem.inFlight,
          queued: sem.queued,
          maxInflight: sem.limit,
          uptimeSec: Math.round((Date.now() - stats.startedAt) / 1000),
          compressionRatio: stats.bytesWireIn > 0 ? Number((stats.bytesRawIn / stats.bytesWireIn).toFixed(2)) : 1,
        });
      }
      if (url.pathname === "/_mux/config" && req.method === "POST") {
        const cfg = await req.json().catch(() => ({})) as { maxInflight?: number };
        if (typeof cfg.maxInflight === "number" && cfg.maxInflight >= 1 && cfg.maxInflight <= 256) {
          sem.setLimit(cfg.maxInflight);
        }
        return Response.json({ maxInflight: sem.limit, inFlight: sem.inFlight, queued: sem.queued });
      }

      stats.requests++;
      // Take the slot before reading the body: a queued request must not hold its conversation in memory
      // (unbounded queues of buffered bodies ran the workstation out of memory, 14 Dec 23:13 UTC).
      try {
        await sem.acquire(req.signal);
      } catch {
        stats.aborted++;
        return new Response("client aborted while queued", { status: 499 });
      }

      let released = false;
      const releaseOnce = () => {
        if (!released) {
          released = true;
          sem.release();
        }
      };

      const hasBody = req.method !== "GET" && req.method !== "HEAD";
      let bodyBytes: Uint8Array | undefined;
      if (hasBody) {
        let wire: Uint8Array;
        try {
          wire = new Uint8Array(await req.arrayBuffer());
        } catch {
          releaseOnce();
          stats.aborted++;
          return new Response("client aborted while sending", { status: 499 });
        }
        stats.bytesWireIn += wire.byteLength;
        if (req.headers.get("x-gw-zstd") === "1") {
          stats.zstdRequests++;
          try {
            bodyBytes = Bun.zstdDecompressSync(wire);
          } catch (err) {
            releaseOnce();
            stats.errors++;
            return new Response(`zstd decompress failed: ${String(err)}`, { status: 400 });
          }
        } else {
          bodyBytes = wire;
        }
        stats.bytesRawIn += bodyBytes.byteLength;
      }

      const fwdHeaders = new Headers();
      req.headers.forEach((v, k) => {
        if (!HOP_REQ.has(k.toLowerCase())) fwdHeaders.set(k, v);
      });
      fwdHeaders.set("accept-encoding", "identity");
      if (bodyBytes !== undefined) {
        fwdHeaders.set("content-length", String(bodyBytes.byteLength));
      }

      const targetBase = upstreamUrl ?? "http://localhost";
      const targetUrl = `${targetBase}${url.pathname}${url.search}`;

      try {
        let upstream: Response | null = null;
        let bufferedBody: Uint8Array | null = null;
        let lastErr: unknown = null;
        let orgRetries = 0;
        let netRetries = 0;
        while (true) {
          upstream = null;
          bufferedBody = null;
          if (req.signal.aborted) {
            stats.aborted++;
            releaseOnce();
            return new Response("client aborted", { status: 499 });
          }
          try {
            const fetchOpts: Record<string, unknown> = {
              method: req.method,
              headers: fwdHeaders,
              body: bodyBytes,
              session,
              signal: req.signal,
              redirect: "manual",
            };
            if (!upstreamUrl) fetchOpts.unix = sockPath;
            upstream = await fetch(targetUrl, fetchOpts as RequestInit);
            if (upstream.status === 400) {
              const cl = Number(upstream.headers.get("content-length") ?? "0");
              if (!cl || cl < 8192) {
                const raw = new Uint8Array(await upstream.arrayBuffer());
                const text = new TextDecoder().decode(raw);
                if (orgRetries < 4 && /is suspended for this organization/i.test(text)) {
                  orgRetries++;
                  stats.orgSuspendedRetries++;
                  await Bun.sleep(200 + Math.floor(Math.random() * 200));
                  continue;
                }
                bufferedBody = raw;
              }
            }
            break;
          } catch (err) {
            upstream = null;
            bufferedBody = null;
            lastErr = err;
            if (req.signal.aborted) break;
            if (netRetries < 2) {
              netRetries++;
              stats.retries++;
              await Bun.sleep(200 * netRetries);
              continue;
            }
            break;
          }
        }
        if (!upstream) {
          releaseOnce();
          if (req.signal.aborted) {
            stats.aborted++;
            return new Response("client aborted", { status: 499 });
          }
          stats.errors++;
          return new Response(`gateway upstream error: ${String(lastErr)}`, { status: 502 });
        }

        const resHeaders = new Headers();
        const decoded = upstream.headers.has("content-encoding");
        upstream.headers.forEach((v, k) => {
          const lk = k.toLowerCase();
          if (HOP_RES.has(lk)) return;
          if (decoded && (lk === "content-encoding" || lk === "content-length")) return;
          resHeaders.set(k, v);
        });

        if (bufferedBody !== null) {
          resHeaders.delete("content-encoding");
          resHeaders.set("content-length", String(bufferedBody.byteLength));
          releaseOnce();
          return new Response(bufferedBody, { status: upstream.status, headers: resHeaders });
        }

        if (!upstream.body) {
          releaseOnce();
          return new Response(null, { status: upstream.status, headers: resHeaders });
        }

        const reader = upstream.body.getReader();
        const stream = new ReadableStream<Uint8Array>({
          async pull(ctrl) {
            try {
              const { value, done } = await reader.read();
              if (done) {
                releaseOnce();
                ctrl.close();
                return;
              }
              ctrl.enqueue(value);
            } catch (err) {
              releaseOnce();
              ctrl.error(err);
            }
          },
          cancel(reason) {
            releaseOnce();
            return reader.cancel(reason).catch(() => {});
          },
        });
        return new Response(stream, { status: upstream.status, headers: resHeaders });
      } catch (err) {
        releaseOnce();
        stats.errors++;
        return new Response(`mux server error: ${String(err)}`, { status: 502 });
      }
    },
  });

  return {
    server,
    port: server.port,
    stats,
    stop() {
      server.stop(true);
      session.close();
      bridge?.stop();
    },
  };
}

if (import.meta.main) {
  process.on("SIGPIPE", () => {});
  const mux = createMuxServer();
  console.log(`GW-MUX-SERVER listening on http://127.0.0.1:${mux.port} (http2+http1, maxInflight=${process.env.GW_MAX_INFLIGHT ?? "96"})`);
  const shutdown = () => { mux.stop(); process.exit(0); };
  process.on("SIGINT", shutdown);
  process.on("SIGTERM", shutdown);
}
