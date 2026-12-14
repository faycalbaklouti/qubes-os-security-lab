import http2 from "node:http2";

const HOP_REQ = new Set([
  "connection", "keep-alive", "proxy-authenticate", "proxy-authorization",
  "te", "trailers", "transfer-encoding", "upgrade", "host", "http2-settings",
  "content-length",
]);
const HOP_RES = new Set([
  "connection", "keep-alive", "proxy-authenticate", "proxy-authorization",
  "te", "trailers", "transfer-encoding", "upgrade", "http2-settings",
]);

export interface MuxClientOptions {
  port?: number;
  hostname?: string;
  upstreams?: string[];
  compressMinBytes?: number;
  pingIntervalMs?: number;
  pingTimeoutMs?: number;
  // http1 (default): pooled HTTP/1.1 keep-alive per tunnel. h2: multiplexed HTTP/2 sessions, which hit HPACK
  // desyncs (GOAWAY code 9, COMPRESSION_ERROR) between Bun's h2 client and Bun.serve under load (14 Dec).
  transport?: "http1" | "h2";
}

interface TunnelSlot {
  url: string;
  session: http2.ClientHttp2Session | null;
  connecting: Promise<http2.ClientHttp2Session> | null;
  active: number;
  failures: number;
  cooldownUntil: number;
  pingTimer: ReturnType<typeof setInterval> | null;
}

export function createMuxClient(opts: MuxClientOptions = {}) {
  const port = opts.port ?? Number(process.env.GW_MUX_CLIENT_PORT ?? "4002");
  const hostname = opts.hostname ?? "127.0.0.1";
  const upstreams = opts.upstreams ?? (process.env.GW_MUX_UPSTREAMS ?? "http://127.0.0.1:4011,http://127.0.0.1:4012,http://127.0.0.1:4013,http://127.0.0.1:4014")
    .split(",").map((s) => s.trim()).filter(Boolean);
  const compressMinBytes = opts.compressMinBytes ?? 1024;
  const pingIntervalMs = opts.pingIntervalMs ?? 20_000;
  const pingTimeoutMs = opts.pingTimeoutMs ?? 5_000;
  const transport = opts.transport ?? (process.env.GW_MUX_TRANSPORT === "h2" ? "h2" : "http1");

  const stats = {
    startedAt: Date.now(),
    requests: 0,
    compressedRequests: 0,
    bytesRawOut: 0,
    bytesWireOut: 0,
    retries: 0,
    errors: 0,
    aborted: 0,
  };

  let closed = false;
  let rr = 0;

  const slots: TunnelSlot[] = upstreams.map((url) => ({
    url,
    session: null,
    connecting: null,
    active: 0,
    failures: 0,
    cooldownUntil: 0,
    pingTimer: null,
  }));

  function dropSlot(slot: TunnelSlot, markFailure: boolean) {
    if (slot.pingTimer) {
      clearInterval(slot.pingTimer);
      slot.pingTimer = null;
    }
    const s = slot.session;
    slot.session = null;
    slot.connecting = null;
    if (s && !s.destroyed) {
      try { s.destroy(); } catch {}
    }
    if (markFailure) {
      slot.failures++;
      slot.cooldownUntil = Date.now() + Math.min(10_000, 500 * Math.pow(2, Math.min(slot.failures - 1, 4)));
    }
  }

  // GOAWAY: the server still finishes the streams it accepted, so close the session gracefully (no new
  // streams, existing ones complete) and let the next request open a fresh session. Destroying it here
  // cancelled every in-flight model call, and the resulting resets drew more GOAWAYs.
  function retireSession(slot: TunnelSlot, s: http2.ClientHttp2Session) {
    if (slot.session === s) {
      if (slot.pingTimer) {
        clearInterval(slot.pingTimer);
        slot.pingTimer = null;
      }
      slot.session = null;
      slot.connecting = null;
    }
    try { s.close(); } catch {}
  }

  function ensureSession(slot: TunnelSlot): Promise<http2.ClientHttp2Session> {
    if (slot.session && !slot.session.closed && !slot.session.destroyed) {
      return Promise.resolve(slot.session);
    }
    if (slot.connecting) return slot.connecting;
    slot.connecting = new Promise((resolve, reject) => {
      const s = http2.connect(slot.url, { peerMaxConcurrentStreams: 256 });
      let settled = false;
      const timer = setTimeout(() => {
        if (!settled) {
          settled = true;
          try { s.destroy(); } catch {}
          dropSlot(slot, true);
          reject(new Error(`h2 connect timeout to ${slot.url}`));
        }
      }, 10_000);

      s.once("connect", () => {
        if (settled) return;
        settled = true;
        clearTimeout(timer);
        slot.session = s;
        slot.connecting = null;
        slot.failures = 0;
        slot.cooldownUntil = 0;
        slot.pingTimer = setInterval(() => {
          if (closed || !slot.session || slot.session.closed || slot.session.destroyed) {
            dropSlot(slot, false);
            return;
          }
          let ponged = false;
          const pt = setTimeout(() => {
            if (!ponged) dropSlot(slot, true);
          }, pingTimeoutMs);
          try {
            slot.session.ping((err) => {
              ponged = true;
              clearTimeout(pt);
              if (err) dropSlot(slot, true);
            });
          } catch {
            clearTimeout(pt);
            dropSlot(slot, true);
          }
        }, pingIntervalMs);
        resolve(s);
      });

      s.on("error", (err) => {
        if (!settled) {
          settled = true;
          clearTimeout(timer);
          dropSlot(slot, true);
          reject(err);
        } else if (slot.session === s) {
          dropSlot(slot, true);
        }
      });

      s.on("close", () => {
        if (!settled) {
          settled = true;
          clearTimeout(timer);
          dropSlot(slot, true);
          reject(new Error(`h2 closed before connect to ${slot.url}`));
        } else if (slot.session === s) {
          dropSlot(slot, false);
        }
      });

      s.on("goaway", (code: number, lastStreamID: number) => {
        console.error(`GOAWAY from ${slot.url} code=${code} lastStreamID=${lastStreamID}`);
        retireSession(slot, s);
      });
    });
    return slot.connecting;
  }

  function pickSlot(exclude?: Set<TunnelSlot>): TunnelSlot {
    const now = Date.now();
    const candidates = slots.filter((s) => !exclude?.has(s));
    const healthy = candidates.filter((s) => s.cooldownUntil <= now);
    const list = healthy.length > 0 ? healthy : candidates;
    let best = list[rr++ % list.length]!;
    for (const s of list) {
      if (s.active < best.active) best = s;
    }
    return best;
  }

  function sendOnSlot(
    slot: TunnelSlot,
    method: string,
    reqPath: string,
    headers: Record<string, string>,
    body: Uint8Array | undefined,
    signal: AbortSignal,
  ): Promise<Response> {
    return new Promise(async (resolve, reject) => {
      let sess: http2.ClientHttp2Session;
      try {
        sess = await ensureSession(slot);
      } catch (err) {
        reject(err);
        return;
      }
      if (signal.aborted) {
        reject(new Error("client aborted"));
        return;
      }

      slot.active++;
      let decremented = false;
      const doneSlot = () => {
        if (!decremented) {
          decremented = true;
          slot.active = Math.max(0, slot.active - 1);
        }
      };

      const h2Headers: http2.OutgoingHttpHeaders = {
        ":method": method,
        ":path": reqPath,
        ...headers,
      };
      const h2Req = sess.request(h2Headers);
      let headersReceived = false;

      const onAbort = () => {
        doneSlot();
        try { h2Req.close(http2.constants.NGHTTP2_CANCEL); } catch {}
        if (!headersReceived) reject(new Error("client aborted"));
      };
      signal.addEventListener("abort", onAbort, { once: true });

      let streamCtrl: ReadableStreamDefaultController<Uint8Array> | null = null;
      let streamClosed = false;

      const bodyStream = new ReadableStream<Uint8Array>({
        start(ctrl) {
          streamCtrl = ctrl;
        },
        cancel() {
          streamClosed = true;
          signal.removeEventListener("abort", onAbort);
          doneSlot();
          try { h2Req.close(http2.constants.NGHTTP2_CANCEL); } catch {}
        },
      });

      h2Req.on("response", (resHdrs) => {
        headersReceived = true;
        const status = Number(resHdrs[":status"] ?? 502);
        const outHeaders = new Headers();
        for (const [k, v] of Object.entries(resHdrs)) {
          if (k.startsWith(":") || HOP_RES.has(k.toLowerCase()) || v === undefined) continue;
          if (Array.isArray(v)) {
            for (const item of v) outHeaders.append(k, item);
          } else {
            outHeaders.set(k, String(v));
          }
        }
        resolve(new Response(status === 204 || status === 304 || method === "HEAD" ? null : bodyStream, {
          status,
          headers: outHeaders,
        }));
      });

      h2Req.on("data", (chunk: Uint8Array) => {
        if (!streamClosed && streamCtrl) {
          try { streamCtrl.enqueue(new Uint8Array(chunk)); } catch {}
        }
      });

      h2Req.on("end", () => {
        signal.removeEventListener("abort", onAbort);
        doneSlot();
        if (!streamClosed && streamCtrl) {
          streamClosed = true;
          try { streamCtrl.close(); } catch {}
        }
      });

      h2Req.on("error", (err) => {
        signal.removeEventListener("abort", onAbort);
        doneSlot();
        if (!headersReceived) {
          reject(err);
        } else if (!streamClosed && streamCtrl) {
          streamClosed = true;
          try { streamCtrl.error(err); } catch {}
        }
      });

      h2Req.on("close", () => {
        signal.removeEventListener("abort", onAbort);
        doneSlot();
        if (!headersReceived) {
          reject(new Error("h2 stream closed before response headers"));
        } else if (!streamClosed && streamCtrl) {
          streamClosed = true;
          const code = h2Req.rstCode ?? http2.constants.NGHTTP2_NO_ERROR;
          if (code !== http2.constants.NGHTTP2_NO_ERROR) {
            // A reset mid-response must reach the caller as an error, not as a short but complete body.
            try { streamCtrl.error(new Error(`h2 stream reset mid-response (code ${code})`)); } catch {}
          } else {
            try { streamCtrl.close(); } catch {}
          }
        }
      });

      if (body && body.byteLength > 0) {
        h2Req.end(body);
      } else {
        h2Req.end();
      }
    });
  }

  async function sendViaFetch(
    slot: TunnelSlot,
    method: string,
    reqPath: string,
    headers: Record<string, string>,
    body: Uint8Array | undefined,
    signal: AbortSignal,
  ): Promise<Response> {
    slot.active++;
    let released = false;
    const release = () => {
      if (!released) {
        released = true;
        slot.active = Math.max(0, slot.active - 1);
      }
    };
    const { "content-length": _length, ...sendHeaders } = headers;
    let upstream: Response;
    try {
      upstream = await fetch(slot.url + reqPath, { method, headers: sendHeaders, body, signal, redirect: "manual" });
    } catch (err) {
      release();
      if (!signal.aborted) {
        slot.failures++;
        slot.cooldownUntil = Date.now() + Math.min(10_000, 500 * Math.pow(2, Math.min(slot.failures - 1, 4)));
      }
      throw err;
    }
    slot.failures = 0;
    slot.cooldownUntil = 0;
    const decoded = upstream.headers.has("content-encoding");
    const outHeaders = new Headers();
    upstream.headers.forEach((v, k) => {
      const lk = k.toLowerCase();
      if (HOP_RES.has(lk)) return;
      if (decoded && (lk === "content-encoding" || lk === "content-length")) return;
      outHeaders.append(k, v);
    });
    if (!upstream.body) {
      release();
      return new Response(null, { status: upstream.status, headers: outHeaders });
    }
    const reader = upstream.body.getReader();
    const stream = new ReadableStream<Uint8Array>({
      async pull(ctrl) {
        try {
          const { value, done } = await reader.read();
          if (done) {
            release();
            ctrl.close();
            return;
          }
          ctrl.enqueue(value);
        } catch (err) {
          release();
          ctrl.error(err);
        }
      },
      cancel(reason) {
        release();
        return reader.cancel(reason).catch(() => {});
      },
    });
    return new Response(stream, { status: upstream.status, headers: outHeaders });
  }

  const server = Bun.serve({
    hostname,
    port,
    idleTimeout: 0,
    async fetch(req) {
      const url = new URL(req.url);
      if (url.pathname === "/_mux/stats") {
        return Response.json({
          ...stats,
          uptimeSec: Math.round((Date.now() - stats.startedAt) / 1000),
          compressionRatio: stats.bytesWireOut > 0 ? Number((stats.bytesRawOut / stats.bytesWireOut).toFixed(2)) : 1,
          transport,
          tunnels: slots.map((s) => ({
            url: s.url,
            connected: transport === "h2" ? Boolean(s.session && !s.session.closed && !s.session.destroyed) : s.cooldownUntil <= Date.now(),
            active: s.active,
            failures: s.failures,
          })),
        });
      }

      stats.requests++;
      const hasBody = req.method !== "GET" && req.method !== "HEAD";
      let wireBody: Uint8Array | undefined;
      const fwdHeaders: Record<string, string> = {};
      req.headers.forEach((v, k) => {
        const lk = k.toLowerCase();
        if (!HOP_REQ.has(lk)) fwdHeaders[lk] = v;
      });

      if (hasBody) {
        const raw = new Uint8Array(await req.arrayBuffer());
        stats.bytesRawOut += raw.byteLength;
        if (raw.byteLength >= compressMinBytes && !fwdHeaders["content-encoding"]) {
          const z = Bun.zstdCompressSync(raw, { level: 1 });
          if (z.byteLength < raw.byteLength) {
            wireBody = z;
            fwdHeaders["x-gw-zstd"] = "1";
            stats.compressedRequests++;
          } else {
            wireBody = raw;
          }
        } else {
          wireBody = raw;
        }
        stats.bytesWireOut += wireBody.byteLength;
        fwdHeaders["content-length"] = String(wireBody.byteLength);
      }

      const tried = new Set<TunnelSlot>();
      const maxAttempts = Math.min(slots.length, 3);
      let lastErr: unknown = null;
      for (let attempt = 0; attempt < maxAttempts; attempt++) {
        if (req.signal.aborted) {
          stats.aborted++;
          return new Response("aborted", { status: 499 });
        }
        const slot = pickSlot(tried);
        tried.add(slot);
        try {
          const send = transport === "h2" ? sendOnSlot : sendViaFetch;
          return await send(slot, req.method, url.pathname + url.search, fwdHeaders, wireBody, req.signal);
        } catch (err) {
          lastErr = err;
          if (req.signal.aborted) {
            stats.aborted++;
            return new Response("aborted", { status: 499 });
          }
          if (attempt + 1 < maxAttempts) stats.retries++;
        }
      }
      stats.errors++;
      return new Response(`all tunnels failed: ${String(lastErr)}`, { status: 502 });
    },
  });

  return {
    server,
    port: server.port,
    stats,
    stop() {
      closed = true;
      for (const s of slots) dropSlot(s, false);
      server.stop(true);
    },
  };
}

if (import.meta.main) {
  const client = createMuxClient();
  console.log(`GW-MUX-CLIENT listening on http://127.0.0.1:${client.port} -> ${process.env.GW_MUX_UPSTREAMS ?? "4011..4014"} (${process.env.GW_MUX_TRANSPORT === "h2" ? "h2" : "http1"})`);
  const shutdown = () => { client.stop(); process.exit(0); };
  process.on("SIGINT", shutdown);
  process.on("SIGTERM", shutdown);
}
