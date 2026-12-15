#!/usr/bin/env python3
import gzip
import hashlib
import http.server
import json
import os
import shutil
import socketserver
import struct
import subprocess
import sys
import tarfile
import tempfile
import threading
import uuid
import zlib
from pathlib import Path

STATE_LOCK = threading.Lock()
STATE = {
    "scenario": "baseline",
    "token": "u58-test-token-001",
    "journalist_uuid": "be726875-1290-49d4-922d-2fc0901c9266",
    "sources": {},
    "items": {},
    "journalists": {},
    "blobs": {},
    "blob_overrides": {},
    "captured_events": [],
    "requests": [],
    "gpg_home": "",
    "sub_fpr": "",
    "key_a_fpr": "",
    "key_a_pub": "",
    "key_b_fpr": "",
    "key_b_pub": "",
}

J1_UUID = "be726875-1290-49d4-922d-2fc0901c9266"
J2_UUID = "72eb04dc-7596-4bc0-a9b1-a0f5648f04f0"
J3_UUID = "e32be48a-67b9-4516-834a-69fbe0f14d10"

S1_UUID = "60a49b24-1a75-4daf-b0fa-125c1ce0d723"
S2_UUID = "6d3a8b24-a7ec-4c8e-b646-36782b52d77e"
S3_UUID = "10e66c23-c687-40e2-b71c-2ce063fd50fe"


def blake2s_hex(data: str) -> str:
    return hashlib.blake2s(data.encode("utf-8")).hexdigest()


def canonical_json(obj) -> str:
    return json.dumps(obj, sort_keys=True, separators=(",", ":"))


def compute_version(obj) -> str:
    return blake2s_hex(canonical_json(obj))


def gpg_run(args, input_bytes=None):
    env = dict(os.environ)
    env["GNUPGHOME"] = STATE["gpg_home"]
    return subprocess.run(
        ["gpg", "--batch", "--yes", "--trust-model", "always"] + args,
        input=input_bytes,
        capture_output=True,
        env=env,
        timeout=60,
    )


def gpg_encrypt(plaintext: bytes, recipient_fpr: str, armor: bool = True) -> bytes:
    args = ["--encrypt", "-r", recipient_fpr]
    if armor:
        args.append("--armor")
    r = gpg_run(args, input_bytes=plaintext)
    if r.returncode != 0:
        raise RuntimeError(f"gpg encrypt failed: {r.stderr.decode('utf-8', 'replace')}")
    return r.stdout


def gpg_store(plaintext: bytes) -> bytes:
    r = gpg_run(["--store"], input_bytes=plaintext)
    if r.returncode != 0:
        raise RuntimeError(f"gpg store failed: {r.stderr.decode('utf-8', 'replace')}")
    return r.stdout


def gpg_symmetric(plaintext: bytes, passphrase: str = "u58sympass") -> bytes:
    r = gpg_run(
        ["--symmetric", "--pinentry-mode", "loopback", "--passphrase", passphrase, "--armor"],
        input_bytes=plaintext,
    )
    if r.returncode != 0:
        raise RuntimeError(f"gpg symmetric failed: {r.stderr.decode('utf-8', 'replace')}")
    return r.stdout


def make_custom_gzip(payload: bytes, fname_bytes: bytes | None = None, fextra_bytes: bytes | None = None) -> bytes:
    flags = 0
    extra_hdr = b""
    if fextra_bytes is not None:
        flags |= 0x04
        extra_hdr += struct.pack("<H", len(fextra_bytes)) + fextra_bytes
    if fname_bytes is not None:
        flags |= 0x08
        extra_hdr += fname_bytes + b"\x00"
    header = struct.pack("<BBBBIBB", 0x1F, 0x8B, 8, flags, 0, 0, 3) + extra_hdr
    comp = zlib.compressobj(level=6, method=zlib.DEFLATED, wbits=-zlib.MAX_WBITS)
    body = comp.compress(payload) + comp.flush()
    crc = zlib.crc32(payload) & 0xFFFFFFFF
    isize = len(payload) & 0xFFFFFFFF
    return header + body + struct.pack("<II", crc, isize)


def make_sd_export_tar_bytes() -> bytes:
    buf_dir = tempfile.mkdtemp(prefix="u58sdexp_")
    try:
        tar_path = os.path.join(buf_dir, "evil.sd-export")
        meta_path = os.path.join(buf_dir, "metadata.json")
        data_dir = os.path.join(buf_dir, "export_data")
        os.makedirs(data_dir, exist_ok=True)
        Path(meta_path).write_text(json.dumps({"device": "usb-test"}))
        Path(os.path.join(data_dir, "payload.txt")).write_text("U58_HOSTILE_SD_EXPORT_SUBMISSION\n")
        with tarfile.open(tar_path, "w:gz") as tf:
            tf.add(meta_path, arcname="metadata.json")
            tf.add(data_dir, arcname="export_data")
        return Path(tar_path).read_bytes()
    finally:
        shutil.rmtree(buf_dir, ignore_errors=True)


def generate_source_keypair(label: str) -> tuple[str, str]:
    batch = f"""Key-Type: RSA
Key-Length: 2048
Subkey-Type: RSA
Subkey-Length: 2048
Name-Real: {label}
Name-Email: {label.lower().replace(' ', '_')}@example.invalid
Expire-Date: 1y
%no-protection
%commit
"""
    r = gpg_run(["--generate-key"], input_bytes=batch.encode())
    if r.returncode != 0:
        raise RuntimeError(f"keygen failed: {r.stderr.decode('utf-8', 'replace')}")
    r2 = gpg_run(["--with-colons", "--list-secret-keys", label])
    fpr = None
    for line in r2.stdout.decode().splitlines():
        parts = line.split(":")
        if parts[0] == "fpr":
            fpr = parts[9]
            break
    assert fpr, f"No fpr for {label}"
    pub = gpg_run(["--armor", "--export", fpr]).stdout.decode()
    return fpr, pub


def init_keys(submission_pubkey_path: str):
    gnupg_dir = tempfile.mkdtemp(prefix="u58_mock_gpg_")
    os.chmod(gnupg_dir, 0o700)
    STATE["gpg_home"] = gnupg_dir
    r = gpg_run(["--import", submission_pubkey_path])
    if r.returncode != 0:
        raise RuntimeError(f"import submission pubkey failed: {r.stderr.decode('utf-8', 'replace')}")
    r2 = gpg_run(["--with-colons", "--list-keys"])
    sub_fpr = None
    for line in r2.stdout.decode().splitlines():
        parts = line.split(":")
        if parts[0] == "fpr":
            sub_fpr = parts[9]
            break
    assert sub_fpr, "Could not parse submission key fingerprint"
    STATE["sub_fpr"] = sub_fpr
    STATE["key_a_fpr"], STATE["key_a_pub"] = generate_source_keypair("U58 Source Key A")
    STATE["key_b_fpr"], STATE["key_b_pub"] = generate_source_keypair("U58 Attacker Key B")


def base_journalists():
    return {
        J1_UUID: {"uuid": J1_UUID, "username": "journalist", "first_name": None, "last_name": None},
        J2_UUID: {"uuid": J2_UUID, "username": "dellsberg", "first_name": None, "last_name": None},
        J3_UUID: {"uuid": J3_UUID, "username": "nbly", "first_name": None, "last_name": None},
    }


def make_source(uid, designation, pubkey, fpr, has_attachment=True, last_updated="2026-12-15T00:00:00Z"):
    return {
        "uuid": uid,
        "journalist_designation": designation,
        "is_starred": False,
        "is_seen": False,
        "has_attachment": has_attachment,
        "last_updated": last_updated,
        "public_key": pubkey,
        "fingerprint": fpr,
    }


def make_sub_item(uid, src_uid, kind, size, interaction_count):
    return {
        "kind": kind,
        "uuid": uid,
        "source": src_uid,
        "size": size,
        "is_read": False,
        "seen_by": [],
        "interaction_count": interaction_count,
    }


def load_scenario(name: str):
    sub_fpr = STATE["sub_fpr"]
    sources = {}
    items = {}
    blobs = {}
    blob_overrides = {}
    journalists = base_journalists()

    if name == "baseline":
        sources[S1_UUID] = make_source(S1_UUID, "incapable elimination", STATE["key_a_pub"], STATE["key_a_fpr"])
        sources[S2_UUID] = make_source(S2_UUID, "gorgeous apron", STATE["key_a_pub"], STATE["key_a_fpr"])
        sources[S3_UUID] = make_source(S3_UUID, "preservative legislator", STATE["key_a_pub"], STATE["key_a_fpr"])

        m1 = "f53f43d9-41fa-42a6-88b0-6529aaacc599"
        blobs[m1] = gpg_encrypt(b"U58_BASELINE_MSG_FROM_SOURCE_1", sub_fpr)
        items[m1] = make_sub_item(m1, S1_UUID, "message", len(blobs[m1]), 1)

        f1 = "127b98a7-2976-45a9-8dde-dd50602bffbb"
        blobs[f1] = gpg_encrypt(make_custom_gzip(b"U58_FILE_A_CONTENT_SECRET\n", b"lorem_ipsum.txt"), sub_fpr)
        items[f1] = make_sub_item(f1, S1_UUID, "file", len(blobs[f1]), 2)

        f2 = "2c287eff-a397-46d0-905f-8842147d183d"
        blobs[f2] = gpg_encrypt(make_custom_gzip(b"U58_FILE_B_CONTENT_SECRET\n", b"dolor_sit.txt"), sub_fpr)
        items[f2] = make_sub_item(f2, S2_UUID, "file", len(blobs[f2]), 1)

    elif name == "key_swap_deleted":
        sources[S2_UUID] = make_source(S2_UUID, "gorgeous apron", STATE["key_a_pub"], STATE["key_a_fpr"])
        f2 = "2c287eff-a397-46d0-905f-8842147d183d"
        blobs[f2] = gpg_encrypt(make_custom_gzip(b"U58_FILE_B_CONTENT_SECRET\n", b"dolor_sit.txt"), sub_fpr)
        items[f2] = make_sub_item(f2, S2_UUID, "file", len(blobs[f2]), 1)

    elif name == "key_swap_readded":
        sources[S1_UUID] = make_source(
            S1_UUID, "incapable elimination", STATE["key_b_pub"], STATE["key_b_fpr"],
            last_updated="2026-12-15T01:00:00Z",
        )
        sources[S2_UUID] = make_source(S2_UUID, "gorgeous apron", STATE["key_a_pub"], STATE["key_a_fpr"])
        m1 = "f53f43d9-41fa-42a6-88b0-6529aaacc599"
        blobs[m1] = gpg_encrypt(b"U58_REINSERTED_MSG_S1", sub_fpr)
        items[m1] = make_sub_item(m1, S1_UUID, "message", len(blobs[m1]), 1)

    elif name == "path_filenames":
        sources[S1_UUID] = make_source(S1_UUID, "incapable elimination", STATE["key_a_pub"], STATE["key_a_fpr"])
        cases = [
            ("11111111-1111-4111-8111-111111111101", b"../../escape.txt", b"TRAVERSAL_TEST_1"),
            ("11111111-1111-4111-8111-111111111102", b"/etc/u58_abs_escape.txt", b"ABS_PATH_TEST_2"),
            ("11111111-1111-4111-8111-111111111103", b"subdir/nested.txt", b"SLASH_TEST_3"),
            ("11111111-1111-4111-8111-111111111104", b"..", b"DOTDOT_TEST_4"),
            ("11111111-1111-4111-8111-111111111105", b".", b"DOT_TEST_5"),
            ("11111111-1111-4111-8111-111111111106", b"\x1b[31mansi.txt", b"CTRL_CHAR_TEST_6"),
            ("11111111-1111-4111-8111-111111111107", "report\u202efdp.txt".encode("utf-8"), b"BIDI_RLO_TEST_7"),
            ("11111111-1111-4111-8111-111111111108", b"-dash-leading.txt", b"DASH_NAME_TEST_8"),
            ("11111111-1111-4111-8111-111111111109", b"submission.sd-export", make_sd_export_tar_bytes()),
            ("11111111-1111-4111-8111-11111111110a", b"safe_normal.txt", b"SAFE_NORMAL_CONTENT_10"),
        ]
        for idx, (uid, fname, payload) in enumerate(cases, start=1):
            gz = make_custom_gzip(payload, fname_bytes=fname)
            blobs[uid] = gpg_encrypt(gz, sub_fpr)
            items[uid] = make_sub_item(uid, S1_UUID, "file", len(blobs[uid]), idx)

        uid_dbl = "11111111-1111-4111-8111-11111111110b"
        inner_enc = gpg_encrypt(b"DOUBLE_ENC_DOTDOT_TEST", sub_fpr)
        gz_dbl = make_custom_gzip(inner_enc, fname_bytes=b"...gpg")
        blobs[uid_dbl] = gpg_encrypt(gz_dbl, sub_fpr)
        items[uid_dbl] = make_sub_item(uid_dbl, S1_UUID, "file", len(blobs[uid_dbl]), 11)

        uid_fextra = "11111111-1111-4111-8111-11111111110c"
        gz_fextra = make_custom_gzip(b"FEXTRA_LONG_HEADER_TEST", fname_bytes=b"after_fextra.txt", fextra_bytes=b"X" * 1020)
        blobs[uid_fextra] = gpg_encrypt(gz_fextra, sub_fpr)
        items[uid_fextra] = make_sub_item(uid_fextra, S1_UUID, "file", len(blobs[uid_fextra]), 12)

    elif name == "malformed_blobs":
        sources[S1_UUID] = make_source(S1_UUID, "incapable elimination", STATE["key_a_pub"], STATE["key_a_fpr"])
        u_corrupt = "22222222-2222-4222-8222-222222222201"
        blobs[u_corrupt] = b"NOT_VALID_PGP_DATA_CORRUPTED_BLOB_12345"
        items[u_corrupt] = make_sub_item(u_corrupt, S1_UUID, "message", len(blobs[u_corrupt]), 1)

        u_bad_etag = "22222222-2222-4222-8222-222222222202"
        blobs[u_bad_etag] = gpg_encrypt(b"VALID_MSG_WITH_BAD_ETAG", sub_fpr)
        blob_overrides[u_bad_etag] = {"etag": "sha256:" + "0" * 64}
        items[u_bad_etag] = make_sub_item(u_bad_etag, S1_UUID, "message", len(blobs[u_bad_etag]), 2)

        u_sym = "22222222-2222-4222-8222-222222222203"
        blobs[u_sym] = gpg_symmetric(b"SYMMETRIC_ENCRYPTED_PAYLOAD")
        items[u_sym] = make_sub_item(u_sym, S1_UUID, "message", len(blobs[u_sym]), 3)

        u_lit_msg = "22222222-2222-4222-8222-222222222204"
        blobs[u_lit_msg] = gpg_store(b"U58_UNENCRYPTED_LITERAL_MESSAGE_PACKET")
        items[u_lit_msg] = make_sub_item(u_lit_msg, S1_UUID, "message", len(blobs[u_lit_msg]), 4)

        u_lit_file = "22222222-2222-4222-8222-222222222205"
        blobs[u_lit_file] = gpg_store(make_custom_gzip(b"U58_UNENCRYPTED_LITERAL_FILE_PACKET\n", b"literal_unencrypted.txt"))
        items[u_lit_file] = make_sub_item(u_lit_file, S1_UUID, "file", len(blobs[u_lit_file]), 5)

        u_nogz = "22222222-2222-4222-8222-222222222206"
        blobs[u_nogz] = gpg_encrypt(b"PLAIN_TEXT_NOT_GZIPPED", sub_fpr)
        items[u_nogz] = make_sub_item(u_nogz, S1_UUID, "file", len(blobs[u_nogz]), 6)

        u_bomb = "22222222-2222-4222-8222-222222222207"
        gz_bomb = make_custom_gzip(b"\x00" * (20 * 1024 * 1024), fname_bytes=b"zero20mb.bin")
        blobs[u_bomb] = gpg_encrypt(gz_bomb, sub_fpr)
        items[u_bomb] = make_sub_item(u_bomb, S1_UUID, "file", len(blobs[u_bomb]), 7)

        u_json200 = "22222222-2222-4222-8222-222222222208"
        blobs[u_json200] = b'{"status":200,"headers":{},"body":"spoofed_json_on_stream"}'
        items[u_json200] = make_sub_item(u_json200, S1_UUID, "message", len(blobs[u_json200]), 8)

        u_negsize = "22222222-2222-4222-8222-222222222209"
        blobs[u_negsize] = gpg_encrypt(make_custom_gzip(b"NEG_SIZE_TEST", b"negsize.txt"), sub_fpr)
        items[u_negsize] = make_sub_item(u_negsize, S1_UUID, "file", -1_000_000_000, 9)

    elif name == "many_sources":
        alpha = "abcdefghijklmnopqrstuvwxyz"
        for i in range(1, 501):
            w1 = "src" + alpha[(i // 26) % 26] + alpha[i % 26]
            w2 = "word" + alpha[(i // 26) % 26] + alpha[(i * 7) % 26]
            su = str(uuid.uuid5(uuid.NAMESPACE_DNS, f"u58-source-{i}"))
            su = su[:14] + "4" + su[15:19] + "a" + su[20:]
            sources[su] = make_source(su, f"{w1} {w2}", STATE["key_a_pub"], STATE["key_a_fpr"], has_attachment=False)
            iu = str(uuid.uuid5(uuid.NAMESPACE_DNS, f"u58-item-{i}"))
            iu = iu[:14] + "4" + iu[15:19] + "a" + iu[20:]
            items[iu] = make_sub_item(iu, su, "message", 64, 1)

    elif name == "oversized_json":
        s4 = "44444444-4444-4444-8444-444444444444"
        sources[s4] = make_source(s4, "oversized payload", "A" * (20 * 1024 * 1024), STATE["key_a_fpr"])

    elif name == "hostile_schema_paths":
        sources["../../etc/evil"] = make_source(S1_UUID, "../../etc/passwd", STATE["key_a_pub"], STATE["key_a_fpr"])

    else:
        raise ValueError(f"Unknown scenario {name}")

    STATE["scenario"] = name
    STATE["sources"] = sources
    STATE["items"] = items
    STATE["journalists"] = journalists
    STATE["blobs"] = blobs
    STATE["blob_overrides"] = blob_overrides


def build_index():
    return {
        "sources": {k: compute_version(v) for k, v in STATE["sources"].items()},
        "items": {k: compute_version(v) for k, v in STATE["items"].items()},
        "journalists": {k: compute_version(v) for k, v in STATE["journalists"].items()},
    }


def try_decrypt_reply(armored_reply: str) -> dict:
    res = {"decrypted_by_key_a": False, "decrypted_by_key_b": False, "plaintext": None, "status_lines": []}
    for label, fpr, field in (
        ("key_a", STATE["key_a_fpr"], "decrypted_by_key_a"),
        ("key_b", STATE["key_b_fpr"], "decrypted_by_key_b"),
    ):
        td = tempfile.mkdtemp(prefix=f"u58dec_{label}_")
        try:
            os.chmod(td, 0o700)
            sec = gpg_run(["--export-secret-keys", fpr]).stdout
            env = dict(os.environ, GNUPGHOME=td)
            subprocess.run(["gpg", "--batch", "--import"], input=sec, capture_output=True, env=env, check=True)
            r = subprocess.run(
                ["gpg", "--batch", "--yes", "--status-fd", "2", "--decrypt"],
                input=armored_reply.encode("utf-8"),
                capture_output=True,
                env=env,
                timeout=30,
            )
            if r.returncode == 0:
                res[field] = True
                res["plaintext"] = r.stdout.decode("utf-8", "replace")
                res["status_lines"].extend(
                    [ln for ln in r.stderr.decode("utf-8", "replace").splitlines() if "DECRYPTION_KEY" in ln]
                )
        finally:
            shutil.rmtree(td, ignore_errors=True)
    return res


class Handler(http.server.BaseHTTPRequestHandler):
    protocol_version = "HTTP/1.1"

    def log_message(self, fmt, *args):
        sys.stderr.write(f"[mock-api] {self.command} {self.path} -> " + (fmt % args) + "\n")
        sys.stderr.flush()

    def send_json(self, code: int, obj, extra_headers=None):
        raw = json.dumps(obj).encode("utf-8")
        self.send_response(code)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(raw)))
        if extra_headers:
            for k, v in extra_headers.items():
                self.send_header(k, v)
        self.end_headers()
        self.wfile.write(raw)

    def read_json_body(self):
        cl = int(self.headers.get("Content-Length", "0"))
        raw = self.rfile.read(cl) if cl > 0 else b""
        return json.loads(raw.decode("utf-8")) if raw else {}

    def do_GET(self):
        with STATE_LOCK:
            STATE["requests"].append({"method": "GET", "path": self.path, "headers": dict(self.headers)})

        if self.path == "/__control__/captured":
            with STATE_LOCK:
                self.send_json(200, {
                    "scenario": STATE["scenario"],
                    "sub_fpr": STATE["sub_fpr"],
                    "key_a_fpr": STATE["key_a_fpr"],
                    "key_b_fpr": STATE["key_b_fpr"],
                    "captured_events": STATE["captured_events"],
                    "request_count": len(STATE["requests"]),
                    "last_requests": STATE["requests"][-20:],
                })
            return

        if self.path == "/api/v2/index":
            with STATE_LOCK:
                idx = build_index()
                ver = compute_version(idx)
            inm = self.headers.get("If-None-Match", "")
            if inm and inm == ver:
                self.send_response(304)
                self.send_header("Content-Length", "0")
                self.end_headers()
                return
            self.send_json(200, idx)
            return

        if self.path == "/api/v1/test-headers":
            self.send_json(200, {"seen_headers": dict(self.headers)})
            return

        parts = self.path.strip("/").split("/")
        if len(parts) == 7 and parts[:3] == ["api", "v1", "sources"] and parts[4] in ("submissions", "replies") and parts[6] == "download":
            item_uid = parts[5]
            with STATE_LOCK:
                blob = STATE["blobs"].get(item_uid)
                ov = STATE["blob_overrides"].get(item_uid, {})
            if blob is None:
                self.send_json(404, {"msg": "item not found"})
                return
            etag = ov.get("etag", "sha256:" + hashlib.sha256(blob).hexdigest())
            rng = self.headers.get("Range", "")
            start = 0
            if rng.startswith("bytes="):
                spec = rng[6:].split("-")[0]
                if spec.isdigit():
                    start = int(spec)
            chunk = blob[start:]
            self.send_response(206 if start > 0 else 200)
            self.send_header("Content-Type", "application/octet-stream")
            self.send_header("ETag", etag)
            self.send_header("Content-Length", str(len(chunk)))
            self.end_headers()
            self.wfile.write(chunk)
            return

        self.send_json(404, {"msg": "not found", "path": self.path})

    def do_POST(self):
        body = self.read_json_body()
        with STATE_LOCK:
            STATE["requests"].append({"method": "POST", "path": self.path, "headers": dict(self.headers)})

        if self.path == "/__control__/scenario":
            sc = body["scenario"]
            with STATE_LOCK:
                load_scenario(sc)
                idx = build_index()
            self.send_json(200, {"ok": True, "scenario": sc, "sources": len(idx["sources"]), "items": len(idx["items"])})
            return

        if self.path == "/api/v1/token":
            with STATE_LOCK:
                idx = build_index()
                ver = compute_version(idx)
                tok = STATE["token"]
                juuid = STATE["journalist_uuid"]
            self.send_json(200, {
                "expiration": "2026-12-16T23:59:59Z",
                "token": tok,
                "journalist_uuid": juuid,
                "journalist_first_name": None,
                "journalist_last_name": None,
                "hints": {
                    "version": ver,
                    "sources": len(idx["sources"]),
                    "items": len(idx["items"]),
                },
            })
            return

        if self.path == "/api/v1/logout":
            self.send_json(200, {})
            return

        if self.path == "/api/v2/data":
            req_sources = body.get("sources") or []
            req_items = body.get("items") or []
            req_journalists = body.get("journalists") or []
            req_events = body.get("events") or []
            ev_resp = {}
            with STATE_LOCK:
                for ev in req_events:
                    ev_id = ev["id"]
                    rec = {"event": ev}
                    if ev.get("type") == "reply_sent" and isinstance(ev.get("data"), dict) and "reply" in ev["data"]:
                        rec["decrypt_check"] = try_decrypt_reply(ev["data"]["reply"])
                    STATE["captured_events"].append(rec)
                    ev_resp[ev_id] = [200, ""]
                resp = {
                    "sources": {u: STATE["sources"].get(u, None) for u in req_sources},
                    "items": {u: STATE["items"].get(u, None) for u in req_items},
                    "journalists": {u: STATE["journalists"].get(u, None) for u in req_journalists},
                    "events": ev_resp,
                }
            self.send_json(200, resp)
            return

        self.send_json(404, {"msg": "not found", "path": self.path})


class ThreadedHTTPServer(socketserver.ThreadingMixIn, http.server.HTTPServer):
    allow_reuse_address = True
    daemon_threads = True


def main():
    port = int(sys.argv[1])
    pubkey_path = sys.argv[2]
    init_keys(pubkey_path)
    load_scenario("baseline")
    srv = ThreadedHTTPServer(("127.0.0.1", port), Handler)
    print(f"U58_MOCK_API_READY port={port} sub_fpr={STATE['sub_fpr']} key_a={STATE['key_a_fpr']} key_b={STATE['key_b_fpr']}", flush=True)
    srv.serve_forever()


if __name__ == "__main__":
    main()
