import { describe, expect, test } from "bun:test";
import { createMuxServer } from "./gw_mux_server.ts";
import { createMuxClient } from "./gw_mux_client.ts";

describe("gw_mux end-to-end", () => {
  test("zstd compression, HTTP/2 multiplexing, immediate SSE streaming, auth headers", async () => {
    let seenHeaders: Record<string, string> = {};
    let seenBodyLen = 0;
    const fakeGw = Bun.serve({
      hostname: "127.0.0.1",
      port: 0,
      idleTimeout: 0,
      async fetch(req) {
        const url = new URL(req.url);
        const body = await req.text();
        seenBodyLen = body.length;
        seenHeaders = {
          auth: req.headers.get("x-api-key") ?? "",
          zstd: req.headers.get("x-gw-zstd") ?? "",
          ver: req.headers.get("anthropic-version") ?? "",
        };
        if (url.pathname === "/v1/messages") {
          const enc = new TextEncoder();
          const stream = new ReadableStream({
            async start(ctrl) {
              for (let i = 0; i < 3; i++) {
                ctrl.enqueue(enc.encode(`data: {"chunk":${i},"len":${body.length}}\n\n`));
                await Bun.sleep(25);
              }
              ctrl.close();
            },
          });
          return new Response(stream, {
            headers: { "content-type": "text/event-stream", "x-request-id": "req-123" },
          });
        }
        return Response.json({ status: "healthy" });
      },
    });
    const srv = createMuxServer({ port: 0, upstreamUrl: `http://127.0.0.1:${fakeGw.port}`, maxInflight: 16 });
    const cli = createMuxClient({ port: 0, upstreams: [`http://127.0.0.1:${srv.port}`], pingIntervalMs: 60_000 });
    try {
      const payload = JSON.stringify({
        messages: Array.from({ length: 40 }, (_, i) => ({
          role: i % 2 ? "assistant" : "user",
          content: `Turn ${i}: verifying Qubes OS dom0 qrexec policy and firewall rules.\n`.repeat(30),
        })),
      });
      const runs = await Promise.all(
        Array.from({ length: 12 }, async () => {
          const res = await fetch(`http://127.0.0.1:${cli.port}/v1/messages`, {
            method: "POST",
            headers: { "content-type": "application/json", "x-api-key": "test-key", "anthropic-version": "2023-06-01" },
            body: payload,
          });
          expect(res.status).toBe(200);
          expect(res.headers.get("x-request-id")).toBe("req-123");
          const reader = res.body!.getReader();
          const dec = new TextDecoder();
          let chunks = 0;
          let full = "";
          while (true) {
            const { value, done } = await reader.read();
            if (done) break;
            chunks++;
            full += dec.decode(value, { stream: true });
          }
          return { chunks, full };
        }),
      );
      expect(runs.length).toBe(12);
      for (const r of runs) {
        expect(r.chunks).toBeGreaterThanOrEqual(2);
        expect(r.full).toContain(`"len":${payload.length}`);
      }
      expect(seenBodyLen).toBe(payload.length);
      expect(seenHeaders.auth).toBe("test-key");
      expect(seenHeaders.ver).toBe("2023-06-01");
      expect(seenHeaders.zstd).toBe("");
      const cStats = await (await fetch(`http://127.0.0.1:${cli.port}/_mux/stats`)).json();
      const sStats = await (await fetch(`http://127.0.0.1:${srv.port}/_mux/stats`)).json();
      expect(cStats.compressedRequests).toBe(12);
      expect(cStats.compressionRatio).toBeGreaterThan(10);
      expect(sStats.zstdRequests).toBe(12);
      expect(sStats.inFlight).toBe(0);
    } finally {
      cli.stop();
      srv.stop();
      fakeGw.stop(true);
    }
  });

  test("bounded concurrency caps upstream in-flight streaming requests and releases on completion", async () => {
    let active = 0;
    let peak = 0;
    const fakeGw = Bun.serve({
      hostname: "127.0.0.1",
      port: 0,
      idleTimeout: 0,
      fetch() {
        active++;
        if (active > peak) peak = active;
        const enc = new TextEncoder();
        const stream = new ReadableStream({
          async start(ctrl) {
            ctrl.enqueue(enc.encode("data: start\n\n"));
            await Bun.sleep(60);
            ctrl.enqueue(enc.encode("data: end\n\n"));
            active--;
            ctrl.close();
          },
        });
        return new Response(stream, { headers: { "content-type": "text/event-stream" } });
      },
    });
    const srv = createMuxServer({ port: 0, upstreamUrl: `http://127.0.0.1:${fakeGw.port}`, maxInflight: 3 });
    const cli = createMuxClient({ port: 0, upstreams: [`http://127.0.0.1:${srv.port}`], pingIntervalMs: 60_000 });
    try {
      const outs = await Promise.all(
        Array.from({ length: 12 }, async () => {
          const r = await fetch(`http://127.0.0.1:${cli.port}/stream`);
          return r.text();
        }),
      );
      expect(outs.every((t) => t.includes("data: end"))).toBe(true);
      expect(peak).toBeLessThanOrEqual(3);
      expect(active).toBe(0);
    } finally {
      cli.stop();
      srv.stop();
      fakeGw.stop(true);
    }
  });

  test("fails over automatically when one tunnel port is dead", async () => {
    const fakeGw = Bun.serve({
      hostname: "127.0.0.1",
      port: 0,
      fetch() { return Response.json({ ok: true }); },
    });
    const srv = createMuxServer({ port: 0, upstreamUrl: `http://127.0.0.1:${fakeGw.port}` });
    const cli = createMuxClient({
      port: 0,
      upstreams: ["http://127.0.0.1:1", `http://127.0.0.1:${srv.port}`],
      pingIntervalMs: 60_000,
    });
    try {
      const results = await Promise.all(
        Array.from({ length: 8 }, async () => (await fetch(`http://127.0.0.1:${cli.port}/health`)).status),
      );
      expect(results.every((s) => s === 200)).toBe(true);
    } finally {
      cli.stop();
      srv.stop();
      fakeGw.stop(true);
    }
  });

  test("direct ConnectTCP bridge spawns 1 child and reuses it across 10 sequential requests", async () => {
    const fakeGw = Bun.serve({
      hostname: "127.0.0.1",
      port: 0,
      fetch() { return Response.json({ status: "healthy" }); },
    });
    const bridgeCmd = ["socat", "STDIO", `TCP:127.0.0.1:${fakeGw.port}`];
    const srv = createMuxServer({ port: 0, connectCmd: bridgeCmd, maxInflight: 8 });
    try {
      for (let i = 0; i < 10; i++) {
        const r = await fetch(`http://127.0.0.1:${srv.port}/health`);
        expect(r.status).toBe(200);
        expect(await r.json()).toEqual({ status: "healthy" });
      }
      const sStats = await (await fetch(`http://127.0.0.1:${srv.port}/_mux/stats`)).json();
      expect(sStats.vchansSpawned).toBe(1);
    } finally {
      srv.stop();
      fakeGw.stop(true);
    }
  });

  test("client abort releases semaphore slot cleanly", async () => {
    const fakeGw = Bun.serve({
      hostname: "127.0.0.1",
      port: 0,
      idleTimeout: 0,
      fetch() {
        const enc = new TextEncoder();
        const stream = new ReadableStream({
          async start(ctrl) {
            ctrl.enqueue(enc.encode("data: tick\n\n"));
            await Bun.sleep(5000);
            try { ctrl.close(); } catch {}
          },
        });
        return new Response(stream, { headers: { "content-type": "text/event-stream" } });
      },
    });
    const srv = createMuxServer({ port: 0, upstreamUrl: `http://127.0.0.1:${fakeGw.port}`, maxInflight: 2 });
    const cli = createMuxClient({ port: 0, upstreams: [`http://127.0.0.1:${srv.port}`], pingIntervalMs: 60_000 });
    try {
      const ac = new AbortController();
      const res = await fetch(`http://127.0.0.1:${cli.port}/slow`, { signal: ac.signal });
      const reader = res.body!.getReader();
      await reader.read();
      ac.abort();
      try { await reader.cancel(); } catch {}
      await Bun.sleep(150);
      const sStats = await (await fetch(`http://127.0.0.1:${srv.port}/_mux/stats`)).json();
      expect(sStats.inFlight).toBe(0);
    } finally {
      cli.stop();
      srv.stop();
      fakeGw.stop(true);
    }
  });

  test("4 MB POST body and gzipped upstream response round-trip intact", async () => {
    const fakeGw = Bun.serve({
      hostname: "127.0.0.1",
      port: 0,
      idleTimeout: 0,
      async fetch(req) {
        const body = await req.text();
        const reply = JSON.stringify({ got: body.length, tail: body.slice(-16) });
        return new Response(Bun.gzipSync(new TextEncoder().encode(reply)), {
          headers: { "content-type": "application/json", "content-encoding": "gzip" },
        });
      },
    });
    const srv = createMuxServer({ port: 0, upstreamUrl: `http://127.0.0.1:${fakeGw.port}` });
    const cli = createMuxClient({ port: 0, upstreams: [`http://127.0.0.1:${srv.port}`], pingIntervalMs: 60_000 });
    try {
      const big = JSON.stringify({ data: "qubes-audit-trace-line-0123456789abcdef\n".repeat(105_000) });
      expect(big.length).toBeGreaterThan(4_000_000);
      const res = await fetch(`http://127.0.0.1:${cli.port}/big`, {
        method: "POST",
        headers: { "content-type": "application/json", "accept-encoding": "gzip" },
        body: big,
      });
      expect(res.status).toBe(200);
      const parsed = await res.json();
      expect(parsed.got).toBe(big.length);
      expect(parsed.tail).toBe(big.slice(-16));
    } finally {
      cli.stop();
      srv.stop();
      fakeGw.stop(true);
    }
  });

  test("30 concurrent 500 KB POSTs through the bridge with 401 responses all succeed without EPIPE", async () => {
    const gw401 = Bun.serve({
      hostname: "127.0.0.1",
      port: 0,
      idleTimeout: 0,
      fetch() {
        return new Response('{"error":"key"}', { status: 401, headers: { "content-type": "application/json" } });
      },
    });
    const srv = createMuxServer({
      port: 0,
      connectCmd: ["socat", "STDIO", `TCP:127.0.0.1:${gw401.port}`],
      maxInflight: 16,
    });
    const cli = createMuxClient({ port: 0, upstreams: [`http://127.0.0.1:${srv.port}`], pingIntervalMs: 60_000 });
    try {
      const payload = JSON.stringify({ data: "a".repeat(500_000) });
      const statuses = await Promise.all(
        Array.from({ length: 30 }, async () => {
          const r = await fetch(`http://127.0.0.1:${cli.port}/v1/messages`, {
            method: "POST",
            headers: { "content-type": "application/json" },
            body: payload,
          });
          await r.text();
          return r.status;
        }),
      );
      expect(statuses.every((s) => s === 401)).toBe(true);
      const sStats = await (await fetch(`http://127.0.0.1:${srv.port}/_mux/stats`)).json();
      expect(sStats.inFlight).toBe(0);
    } finally {
      cli.stop();
      srv.stop();
      gw401.stop(true);
    }
  });

  test("abrupt backend close mid-POST does not crash the server or leak slots", async () => {
    const abrupt = Bun.listen({
      hostname: "127.0.0.1",
      port: 0,
      socket: {
        data(sock) {
          sock.write("HTTP/1.1 401 Unauthorized\r\nContent-Length: 2\r\nConnection: close\r\n\r\nno");
          sock.end();
        },
      },
    });
    const srv = createMuxServer({
      port: 0,
      connectCmd: ["socat", "STDIO", `TCP:127.0.0.1:${abrupt.port}`],
      maxInflight: 8,
    });
    try {
      const payload = JSON.stringify({ data: "b".repeat(500_000) });
      await Promise.all(
        Array.from({ length: 16 }, () =>
          fetch(`http://127.0.0.1:${srv.port}/v1/messages`, { method: "POST", body: payload }).then((r) => r.text()),
        ),
      );
      const sStats = await (await fetch(`http://127.0.0.1:${srv.port}/_mux/stats`)).json();
      expect(sStats.inFlight).toBe(0);
    } finally {
      srv.stop();
      abrupt.stop(true);
    }
  });

  test("a server GOAWAY lets the in-flight stream finish and is not retried", async () => {
    const nodeHttp2 = await import("node:http2");
    let requests = 0;
    const h2 = nodeHttp2.createServer();
    h2.on("stream", (stream) => {
      requests++;
      stream.respond({ ":status": 200, "content-type": "text/plain" });
      stream.write("a");
      stream.session?.goaway(nodeHttp2.constants.NGHTTP2_NO_ERROR, stream.id);
      setImmediate(() => stream.end("b"));
    });
    await new Promise<void>((resolve) => h2.listen(0, "127.0.0.1", () => resolve()));
    const port = (h2.address() as { port: number }).port;
    const cli = createMuxClient({ port: 0, upstreams: [`http://127.0.0.1:${port}`], pingIntervalMs: 60_000, transport: "h2" });
    try {
      const res = await fetch(`http://127.0.0.1:${cli.port}/v1/messages`, { method: "POST", body: "{}" });
      expect(res.status).toBe(200);
      expect(await res.text()).toBe("ab");
      expect(requests).toBe(1);
    } finally {
      cli.stop();
      h2.close();
    }
  });

  test("POST /_mux/config raises maxInflight live and immediately drains queued waiters", async () => {
    const releases: Array<() => void> = [];
    let arrived = 0;
    let notifyArrived: (() => void) | null = null;
    const waitArrived = (target: number) =>
      arrived >= target
        ? Promise.resolve()
        : new Promise<void>((res) => {
            const check = () => {
              if (arrived >= target) res();
              else notifyArrived = check;
            };
            notifyArrived = check;
          });
    const fakeGw = Bun.serve({
      hostname: "127.0.0.1",
      port: 0,
      idleTimeout: 0,
      fetch() {
        arrived++;
        notifyArrived?.();
        return new Promise((resolve) => {
          releases.push(() => resolve(new Response("ok")));
        });
      },
    });
    const srv = createMuxServer({ port: 0, upstreamUrl: `http://127.0.0.1:${fakeGw.port}`, maxInflight: 1 });
    try {
      const p1 = fetch(`http://127.0.0.1:${srv.port}/r1`).then((r) => r.text());
      await waitArrived(1);
      const p2 = fetch(`http://127.0.0.1:${srv.port}/r2`).then((r) => r.text());
      // Wait until p2 is observed in the server queue
      while ((await (await fetch(`http://127.0.0.1:${srv.port}/_mux/stats`)).json()).queued < 1) {
        await Bun.sleep(10);
      }
      const cfgRes = await (await fetch(`http://127.0.0.1:${srv.port}/_mux/config`, {
        method: "POST",
        headers: { "content-type": "application/json" },
        body: JSON.stringify({ maxInflight: 4 }),
      })).json();
      expect(cfgRes.maxInflight).toBe(4);
      await waitArrived(2);
      expect(arrived).toBe(2);
      for (const r of releases) r();
      expect(await Promise.all([p1, p2])).toEqual(["ok", "ok"]);
      const sStats = await (await fetch(`http://127.0.0.1:${srv.port}/_mux/stats`)).json();
      expect(sStats.inFlight).toBe(0);
      expect(sStats.queued).toBe(0);
    } finally {
      for (const r of releases) r();
      srv.stop();
      fakeGw.stop(true);
    }
  });
});
