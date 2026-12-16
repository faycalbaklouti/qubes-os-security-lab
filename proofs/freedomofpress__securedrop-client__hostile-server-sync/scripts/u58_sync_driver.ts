import fs from "fs";
import os from "os";
import path from "path";
import { spawnSync } from "child_process";

import { Config } from "../src/securedrop-client/app/src/main/config";
import { Crypto } from "../src/securedrop-client/app/src/main/crypto";
import { Storage } from "../src/securedrop-client/app/src/main/storage";
import { Datastore } from "../src/securedrop-client/app/src/main/datastore";
import { proxyJSONRequest } from "../src/securedrop-client/app/src/main/proxy";
import { syncMetadata } from "../src/securedrop-client/app/src/main/sync";
import { TaskQueue } from "../src/securedrop-client/app/src/main/fetch/queue";
import { API_MINOR_VERSION, TokenResponseSchema } from "../src/securedrop-client/app/src/schemas";
import { FetchStatus, type ms } from "../src/securedrop-client/app/src/types";

const S1_UUID = "60a49b24-1a75-4daf-b0fa-125c1ce0d723";

function sleep(msVal: number) {
  return new Promise((r) => setTimeout(r, msVal));
}

async function switchScenario(scenario: string) {
  const r = await proxyJSONRequest(
    {
      method: "POST",
      path_query: "/__control__/scenario",
      stream: false,
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({ scenario }),
    },
    undefined,
    60_000 as ms,
  );
  console.log(`[SCENARIO] ${scenario} -> status=${r.status} data=${JSON.stringify(r.data)}`);
  return r;
}

async function getCaptured() {
  const r = await proxyJSONRequest(
    {
      method: "GET",
      path_query: "/__control__/captured",
      stream: false,
      headers: {},
    },
    undefined,
    30_000 as ms,
  );
  return r.data;
}

async function drainQueue(q: TaskQueue, db: Datastore, token: string, itemIds: string[], maxSec = 120) {
  q.queueFetches({ authToken: token });
  const deadline = Date.now() + maxSec * 1000;
  while (Date.now() < deadline) {
    let pending = 0;
    for (const id of itemIds) {
      const it = db.getItem(id);
      if (!it) continue;
      if (
        it.fetch_status === FetchStatus.Complete ||
        it.fetch_status === FetchStatus.FailedTerminal ||
        it.fetch_status === FetchStatus.Cancelled ||
        it.fetch_status === FetchStatus.Paused
      ) {
        continue;
      }
      pending++;
    }
    if (pending === 0) break;
    q.queueFetches({ authToken: token });
    await sleep(1000);
  }
}

function listFilesTree(root: string): string[] {
  const out: string[] = [];
  if (!fs.existsSync(root)) return out;
  function walk(dir: string) {
    for (const ent of fs.readdirSync(dir, { withFileTypes: true })) {
      const full = path.join(dir, ent.name);
      if (ent.isDirectory()) {
        walk(full);
      } else {
        const st = fs.statSync(full);
        out.push(`${full} (size=${st.size})`);
      }
    }
  }
  walk(root);
  return out.sort();
}

async function main() {
  const mode = process.argv[2] || "all";
  const cfg = Config.load(false);
  console.log("CONFIG:", JSON.stringify(cfg));
  const cryptoInst = Crypto.initialize({
    isQubes: cfg.is_qubes,
    qubesGpgDomain: cfg.qubes_gpg_domain,
    submissionKeyFingerprint: cfg.sd_submission_key_fpr,
  });
  const storage = new Storage();
  const db = new Datastore(cryptoInst, storage);
  const q = new TaskQueue(db);

  const loginResp = await proxyJSONRequest(
    {
      method: "POST",
      path_query: "/api/v1/token",
      stream: false,
      body: JSON.stringify({ username: "journalist", passphrase: "p", one_time_code: "000000" }),
      headers: { Prefer: `securedrop=${API_MINOR_VERSION}` },
    },
    undefined,
    30_000 as ms,
  );
  const tok = TokenResponseSchema.parse(loginResp.data);
  const authToken = tok.token;
  console.log("LOGIN_OK:", JSON.stringify({ journalist: tok.journalist_uuid, hints: tok.hints }));

  if (mode === "all" || mode === "baseline") {
    console.log("\n=== 1. BASELINE SYNC (data.yaml fixtures) ===");
    await switchScenario("baseline");
    const st = await syncMetadata(db, authToken);
    console.log("BASELINE_SYNC_STATUS:", st);
    const f1 = "127b98a7-2976-45a9-8dde-dd50602bffbb";
    const f2 = "2c287eff-a397-46d0-905f-8842147d183d";
    const m1 = "f53f43d9-41fa-42a6-88b0-6529aaacc599";
    db.updateFetchStatus(f1, FetchStatus.DownloadInProgress);
    db.updateFetchStatus(f2, FetchStatus.DownloadInProgress);
    await drainQueue(q, db, authToken, [m1, f1, f2], 120);
    for (const id of [m1, f1, f2]) {
      const it = db.getItem(id);
      console.log("BASELINE_ITEM:", id, JSON.stringify({
        kind: it?.data.kind,
        status: it?.fetch_status,
        plaintext: it?.plaintext,
        filename: it?.filename,
        decrypted_size: it?.decrypted_size,
      }));
    }
    console.log("FILES_TREE:", JSON.stringify(listFilesTree(path.join(os.homedir(), ".config/SecureDrop/files"))));
  }

  if (mode === "all" || mode === "hostile_schema") {
    console.log("\n=== 2. HOSTILE SCHEMA PATHS (UUID & DESIGNATION TRAVERSAL) ===");
    await switchScenario("hostile_schema_paths");
    try {
      await syncMetadata(db, authToken);
      console.log("HOSTILE_SCHEMA_RESULT: UNEXPECTED_ACCEPT");
    } catch (e) {
      console.log("HOSTILE_SCHEMA_RESULT: REJECTED", String(e).slice(0, 300));
    }
  }

  if (mode === "all" || mode === "path_filenames") {
    console.log("\n=== 3. PATH-LIKE & HOSTILE GZIP FILENAMES ===");
    await switchScenario("path_filenames");
    const st = await syncMetadata(db, authToken);
    console.log("PATH_FILENAMES_SYNC:", st);
    const ids = [
      "11111111-1111-4111-8111-111111111101",
      "11111111-1111-4111-8111-111111111102",
      "11111111-1111-4111-8111-111111111103",
      "11111111-1111-4111-8111-111111111104",
      "11111111-1111-4111-8111-111111111105",
      "11111111-1111-4111-8111-111111111106",
      "11111111-1111-4111-8111-111111111107",
      "11111111-1111-4111-8111-111111111108",
      "11111111-1111-4111-8111-111111111109",
      "11111111-1111-4111-8111-11111111110a",
      "11111111-1111-4111-8111-11111111110b",
      "11111111-1111-4111-8111-11111111110c",
    ];
    for (const id of ids) {
      db.updateFetchStatus(id, FetchStatus.DownloadInProgress);
    }
    await drainQueue(q, db, authToken, ids, 180);
    for (const id of ids) {
      const it = db.getItem(id);
      console.log("PATH_ITEM:", id, JSON.stringify({
        status: it?.fetch_status,
        filename: it?.filename,
        decrypted_size: it?.decrypted_size,
        dbl_fpr: it?.doubleEncryptedKeyFingerprint,
      }));
    }
    console.log("ESCAPE_CHECKS:", JSON.stringify({
      escape_in_files: fs.existsSync(path.join(os.homedir(), ".config/SecureDrop/files/escape.txt")),
      escape_in_sd: fs.existsSync(path.join(os.homedir(), ".config/SecureDrop/escape.txt")),
      escape_in_etc: fs.existsSync("/etc/u58_abs_escape.txt"),
    }));
    console.log("FILES_TREE_AFTER_PATHS:", JSON.stringify(listFilesTree(path.join(os.homedir(), ".config/SecureDrop/files"))));
  }

  if (mode === "all" || mode === "malformed_blobs") {
    console.log("\n=== 4. MALFORMED ENCRYPTED BLOBS, LITERAL PACKETS, GZIP BOMB, STREAM CONFUSION, NEGATIVE SIZE ===");
    await switchScenario("malformed_blobs");
    const st = await syncMetadata(db, authToken);
    console.log("MALFORMED_SYNC:", st);
    const ids = [
      "22222222-2222-4222-8222-222222222201",
      "22222222-2222-4222-8222-222222222202",
      "22222222-2222-4222-8222-222222222203",
      "22222222-2222-4222-8222-222222222204",
      "22222222-2222-4222-8222-222222222205",
      "22222222-2222-4222-8222-222222222206",
      "22222222-2222-4222-8222-222222222207",
      "22222222-2222-4222-8222-222222222208",
      "22222222-2222-4222-8222-222222222209",
    ];
    for (const id of ids.slice(4)) {
      db.updateFetchStatus(id, FetchStatus.DownloadInProgress);
    }
    await drainQueue(q, db, authToken, ids, 180);
    for (const id of ids) {
      const it = db.getItem(id);
      console.log("MALFORMED_ITEM:", id, JSON.stringify({
        kind: it?.data.kind,
        meta_size: it?.data.size,
        status: it?.fetch_status,
        progress: it?.fetch_progress,
        plaintext: it?.plaintext,
        filename: it?.filename,
        decrypted_size: it?.decrypted_size,
      }));
    }
  }

  if (mode === "all" || mode === "many_sources") {
    console.log("\n=== 5. MANY SOURCES (500 SOURCES + 500 ITEMS) ===");
    await switchScenario("many_sources");
    const t0 = Date.now();
    const st = await syncMetadata(db, authToken);
    const dt = Date.now() - t0;
    const idx = db.getIndex();
    console.log("MANY_SOURCES_RESULT:", JSON.stringify({
      status: st,
      elapsed_ms: dt,
      sources_count: Object.keys(idx.sources).length,
      items_count: Object.keys(idx.items).length,
    }));
  }

  if (mode === "all" || mode === "oversized_json") {
    console.log("\n=== 6. OVERSIZED JSON RESPONSE (20 MB) & SD-PROXY STDIN/HEADER PROBES ===");
    await switchScenario("oversized_json");
    const t0 = Date.now();
    try {
      const st = await syncMetadata(db, authToken);
      const s4 = db.getSource("44444444-4444-4444-8444-444444444444");
      console.log("OVERSIZED_JSON_RESULT:", JSON.stringify({
        status: st,
        elapsed_ms: Date.now() - t0,
        stored_pubkey_len: s4?.data.public_key.length,
      }));
    } catch (e) {
      console.log("OVERSIZED_JSON_ERROR:", Date.now() - t0, "ms", String(e).slice(0, 300));
    }

    const rUp = spawnSync(
      "/usr/lib/qubes/qrexec-client-vm",
      ["sd-proxy", "securedrop.Proxy"],
      {
        input: JSON.stringify({
          method: "GET",
          path_query: "/api/v1/test-headers",
          stream: false,
          headers: { "X-Request-ID": "NOT-A-UUID-UPPERCASE" },
        }) + "\n",
        encoding: "utf8",
        timeout: 30000,
      },
    );
    console.log("PROXY_UPPERCASE_REQID:", JSON.stringify({ rc: rUp.status, stdout: rUp.stdout.trim(), stderr: rUp.stderr.trim() }));

    const rLow = spawnSync(
      "/usr/lib/qubes/qrexec-client-vm",
      ["sd-proxy", "securedrop.Proxy"],
      {
        input: JSON.stringify({
          method: "GET",
          path_query: "/api/v1/test-headers",
          stream: false,
          headers: { "x-request-id": "NOT-A-UUID-LOWERCASE" },
        }) + "\n",
        encoding: "utf8",
        timeout: 30000,
      },
    );
    console.log("PROXY_LOWERCASE_REQID:", JSON.stringify({ rc: rLow.status, stdout: rLow.stdout.trim(), stderr: rLow.stderr.trim() }));

    const bigBody = "B".repeat(5_100_000);
    const rBig = spawnSync(
      "/usr/lib/qubes/qrexec-client-vm",
      ["sd-proxy", "securedrop.Proxy"],
      {
        input: JSON.stringify({
          method: "POST",
          path_query: "/api/v2/data",
          stream: false,
          body: bigBody,
        }) + "\n",
        encoding: "utf8",
        timeout: 30000,
      },
    );
    console.log("PROXY_STDIN_OVER_5MB:", JSON.stringify({ rc: rBig.status, stdout: rBig.stdout.trim(), stderr: rBig.stderr.trim() }));
  }

  if (mode === "all" || mode === "key_swap_f06") {
    console.log("\n=== 7. FINDING 06 END-TO-END SOURCE DELETE + RE-ADD KEY SWAP & IN-PLACE UPDATE CHECK ===");
    await switchScenario("baseline");
    await syncMetadata(db, authToken);
    const beforeSrc = db.getSource(S1_UUID);
    console.log("S1_BEFORE_FPR:", beforeSrc?.data.fingerprint);

    await switchScenario("key_swap_deleted");
    const stDel = await syncMetadata(db, authToken);
    console.log("SYNC_DELETED_STATUS:", stDel, "S1_IN_DB:", db.getSource(S1_UUID) !== null);

    await switchScenario("key_swap_readded");
    const stRe = await syncMetadata(db, authToken);
    const afterSrc = db.getSource(S1_UUID);
    console.log("SYNC_READDED_STATUS:", stRe, "S1_AFTER_FPR:", afterSrc?.data.fingerprint);

    const evId = await db.addPendingReplySentEvent("U58_CONFIDENTIAL_JOURNALIST_REPLY_TO_S1", S1_UUID, 2);
    console.log("QUEUED_REPLY_EVENT_ID:", evId);
    const stReply = await syncMetadata(db, authToken);
    console.log("SYNC_REPLY_STATUS:", stReply);

    const cap = await getCaptured();
    console.log("CAPTURED_REPLY_DECRYPTION:", JSON.stringify(cap));

    await switchScenario("baseline");
    try {
      await syncMetadata(db, authToken);
      console.log("INPLACE_KEY_SWAP_CHECK: UNEXPECTED_ACCEPT");
    } catch (e) {
      console.log("INPLACE_KEY_SWAP_CHECK: REJECTED_BY_TRIGGER", String(e).slice(0, 200));
    }
  }

  if (mode === "all") {
    console.log("\n=== 8. RE-SYNC PATH FILENAMES FOR SD-VIEWER OPENING CHECKS ===");
    await switchScenario("key_swap_deleted");
    await syncMetadata(db, authToken);
    await switchScenario("path_filenames");
    await syncMetadata(db, authToken);
    const openIds = [
      "11111111-1111-4111-8111-111111111107",
      "11111111-1111-4111-8111-111111111108",
      "11111111-1111-4111-8111-111111111109",
      "11111111-1111-4111-8111-11111111110a",
    ];
    for (const id of openIds) {
      db.updateFetchStatus(id, FetchStatus.DownloadInProgress);
    }
    await drainQueue(q, db, authToken, openIds, 120);
  }

  db.close();
  process.exit(0);
}

main().catch((err) => {
  console.error("FATAL:", err);
  process.exit(1);
});
