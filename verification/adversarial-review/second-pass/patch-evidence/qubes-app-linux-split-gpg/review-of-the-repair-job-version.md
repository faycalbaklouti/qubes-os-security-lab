# Code-Correctness Review: `qubes-app-linux-split-gpg` (`2418209`, `e6beabf`)

Reviewed series `origin/main..fix/security-hardening` (`fc30cff` / `v2.0.88` -> `2418209` *"Disallow --trusted-key"* -> `e6beabf` *"Allow only always, direct and auto as --trust-model"*) against GnuPG 2.4.9 (`g10/`), live GnuPG 2.4.4 behavior, and the test logs in `logs/`.

---

## (a) Sentence-by-Sentence Audit of Commit Messages and `src/gpg-common.c` Comment

### Summary of Stored-State Behavior by `--trust-model` Value in GnuPG 2.4

| `--trust-model` | Creates `trustdb.gpg` if missing? | Changes `trustdb.gpg` when it already exists? | Creates or updates `tofu.db`? |
|---|---|---|---|
| `always` (`TM_ALWAYS`) | **No.** `setup_trustdb(opt.trust_model != TM_ALWAYS, ...)` passes `level = 0` (`gpg.c:4375`), so `init_trustdb(ctrl, 0)` calls `tdbio_set_dbname(..., create=0, ...)` (`trustdb.c:624`, `tdbio.c:682-686`). | **No.** Skips `verify_own_keys()`, `tdbio_db_matches_options()`, and `validate_keys()` (`trustdb.c:663-673, 1201-1203`). | **No.** |
| `direct` (`TM_DIRECT`) | **Yes, if a command calls `init_trustdb(ctrl, 0)`** (e.g., `-k`, `--verify`, `-e`). `level` is `1` (`gpg.c:4375`), so `tdbio_set_dbname(..., create=1, ...)` creates `trustdb.gpg` storing `TM_PGP` (`trustdb.c:624`, `tdbio.c:606-609, 717-757`). | **No** (barring repair of a corrupt 1-record trustdb missing its hash table, `tdbio.c:986-999`). Skips `verify_own_keys()`, `tdbio_db_matches_options()`, and `validate_keys()` (`trustdb.c:663-673, 1201-1203`), and `tdb_get_validity_core()` only reads ownertrust via `tdb_get_ownertrust()` (`trustdb.c:1278-1284`). | **No.** |
| `auto` (`TM_AUTO`) | **Yes, if a command calls `init_trustdb(ctrl, 0)`** (`gpg.c:4375`, `trustdb.c:624`, `tdbio.c:606-609, 717-757`), storing `TM_PGP`. | **Cannot change `vr.r.ver.trust_model` in a valid GnuPG 2.4 `trustdb.gpg` (`TM_PGP` or `TM_CLASSIC`), BUT CAN modify `trustdb.gpg`:** `init_trustdb()` resolves `TM_AUTO` via `tdbio_read_model()` (`trustdb.c:640-656`) *before* line `663`, so `opt.trust_model` becomes `TM_PGP`/`TM_CLASSIC` and **does** run `verify_own_keys()`, `tdbio_db_matches_options()`, and `tdb_check_trustdb_stale()` (`trustdb.c:663-673, 1201-1225`). Thus: (1) if `gpg.conf` set `trust-model direct` or `always` (so default requests never touch `trustdb.gpg`) alongside `trusted-key`, changed `marginals-needed`/`completes-needed`/`max-cert-depth`/`min-cert-level`, or a pending `nextcheck`, `--trust-model auto` overrides `gpg.conf` and runs `verify_own_keys()` / `validate_keys()` + `tdbio_update_version_record()` (`trustdb.c:2460`), rewriting `RECTYPE_TRUST`, `RECTYPE_VALID`, and `RECTYPE_VER` in `trustdb.gpg`; (2) whenever `nextcheck` is due (`vr.r.ver.nextcheck <= now`), `auto` runs `validate_keys()` (same as omitting `--trust-model`); (3) if a legacy GnuPG 2.1 `trustdb.gpg` stored `TM_TOFU`/`TM_TOFU_PGP` or a corrupt model byte (`trustdb.c:647-656`), `auto` can rewrite `vr.r.ver.trust_model` to `TM_PGP` (`tdbio.c:561-574`). | **No** on any GnuPG 2.4 `trustdb.gpg` (only if a legacy GnuPG 2.1 `trustdb.gpg` stored byte `TM_TOFU`/`TM_TOFU_PGP`, which `init_trustdb()` still honors at `trustdb.c:649-650`). |
| `pgp` (`TM_PGP`) / `classic` (`TM_CLASSIC`) | **Yes** (`gpg.c:4375`, `tdbio.c:606-607`), storing the requested model. | **Yes**, when a command reaches `tdb_check_trustdb_stale()` without `--no-auto-check-trustdb` and either `!tdbio_db_matches_options()` (e.g., stored model differs) or `nextcheck` is due (`trustdb.c:663-673, 1201-1225, 2460`; `tdbio.c:554-580, 862-893`). | **No.** |
| `tofu` (`TM_TOFU`) / `tofu+pgp` (`TM_TOFU_PGP`) | **Yes** (`gpg.c:4375`, `tdbio.c:596-609`), storing `TM_PGP`. | **Yes!** `tdbio_db_matches_options()` (`tdbio.c:882-883`) and `tdbio_update_version_record()` (`tdbio.c:561-563`) map `TM_TOFU` and `TM_TOFU_PGP` to `TM_PGP`. On a backend whose `trustdb.gpg` stores `classic`, `--trust-model tofu -k` or `--trust-model tofu+pgp -k` sees `tm != opt_tm`, runs `validate_keys()`, and **overwrites the stored model in `trustdb.gpg` from `classic` to `pgp`**. Moreover, `TM_TOFU` calls `reset_trust_records()` (`trustdb.c:2227`) and then jumps to `leave:` (`trustdb.c:2279-2280`), wiping all non-UTK `RECTYPE_VALID` entries in `trustdb.gpg`. | **Yes**, when a command reaches `opendbs()` (`tofu.c:942-952`) via `tdb_get_validity_core()` (`trustdb.c:1287-1399`) or `tofu_register_encryption()` (`pkclist.c:1364-1375`): creates `tofu.db` if absent and records bindings/statistics unless `--dry-run` (`tofu.c:1108-1145`). |

---

### Commit 1 (`2418209` — *"Disallow --trusted-key"*)

1. **Sentence 1:** *"With the default trust model (auto, which uses the pgp model stored in a new trustdb.gpg), GnuPG writes every key given with --trusted-key into the backend's trustdb.gpg with ultimate owner trust."*
   - **Status:** **Overstated / missing conditions.**
   - **Evidence:** Default `TM_AUTO` (`gpg.c:2502`), `TM_PGP` in a new `trustdb.gpg` (`tdbio.c:606-609`), and `opt.trust_model = tdbio_read_model()` (`trustdb.c:640-644`) are exact. However, GnuPG does **not** write *every* key given with `--trusted-key` (even when present in the keyring):
     1. `tdb_register_trusted_key()` (`trustdb.c:297-322`) ignores `"none"` and accepts only a 16-hex-digit long key ID or a 20-/32-byte fingerprint (`KEYDB_SEARCH_MODE_LONG_KID` or `KEYDB_SEARCH_MODE_FPR`); short key IDs and user IDs/emails are rejected (`"'%s' is not a valid long keyID"`), and `verify_own_keys()` looks up a primary key via `get_pubkey_with_ldap_fallback()` -> `get_pubkey_bykid()` (`trustdb.c:456`, `getkey.c:496-512`), so subkey IDs are skipped too.
     2. `verify_own_keys()` only runs when the command calls `init_trustdb()` with `level == 1` (`gpg.c:4349-4377`, `trustdb.c:668-669`). Allowed split-gpg commands that do not call `init_trustdb()` (e.g., `--version`, `--list-config` at `gpg.c:4357`, `--export`, `--export-ssh-key`, `-c`, `--store`) or set `level = 0` (`--export-ownertrust` at `gpg.c:4361-4362`) never write `--trusted-key` to `trustdb.gpg`.
   - **Corrected wording:** *"With the default trust model (auto, which uses the pgp model stored in a new trustdb.gpg), when a command initializes the trustdb for normal use (such as -k, --verify, or -e) and is given a primary key's long key ID or fingerprint via --trusted-key, GnuPG writes that key into the backend's trustdb.gpg with ultimate owner trust if its public key is in the backend's keyring."*

2. **Sentence 2:** *"The entry stays after the request: later requests from any client of the same backend that do not pass --trusted-key get TRUST_ULTIMATE for signatures made with that key."*
   - **Status:** **Missing conditions.**
   - **Evidence:** The record persists because `verify_own_keys()` only clears `flags & 1` records when `any_trusted_key_seen` is non-zero (`trustdb.c:73, 296, 420-438`). However, a later `--verify` reports `TRUST_ULTIMATE` only when:
     1. The key and signing subkey are not expired (expired keys are skipped in `validate_keys()` at `trustdb.c:2248-2253` and forced to `TRUST_EXPIRED` in `get_validity()` at `trust.c:388-390`, emitting no `TRUST_ULTIMATE` in `pkclist.c:720-723`), and the primary key has at least one user ID (`trustdb.c:2263-2268`).
     2. `validate_keys()` has run to populate `RECTYPE_VALID` (`trustdb.c:1209-1223, 1420-1447`), i.e., `--no-auto-check-trustdb` (allowed in `gpg-common.h:168`) was not active on both requests.
     3. The later request does not use `--trust-model always` / `--always-trust`, under which `check_signatures_trust()` jumps to `leave:` without emitting any `TRUST_*` status line (`pkclist.c:590-597, 780`). (Also, if the backend's `gpg.conf` has any `trusted-key` line, `any_trusted_key_seen` is `1` on later requests and `verify_own_keys()` clears `rec.r.trust.ownertrust` on disk at `trustdb.c:420-437`, so `TRUST_ULTIMATE` is removed after the next trustdb rebuild.)
   - **Corrected wording:** *"When the backend's gpg.conf has no trusted-key option, the entry stays in trustdb.gpg: once the trustdb is checked (unless suppressed by --no-auto-check-trustdb), later --verify requests under the default or direct trust model from any client of the same backend get TRUST_ULTIMATE for signatures made by a non-expired key with a user ID."*

3. **Sentence 3:** *"This needs the key's public key in the backend's keyring."*
   - **Status:** **Supported** (`trustdb.c:456-466`; `gpg-server.c:80` passes `--disable-dirmngr`, disabling LDAP fallback in `getkey.c:506-531`). Can be folded into Sentence 1 as above, noting it must be a primary key (`getkey.c:496-499`).

4. **Sentence 4:** *"Remove --trusted-key from the allowed options, so that gpg-client and gpg-server reject it with \"Forbidden option: --trusted-key\"."*
   - **Status:** **Mostly supported** (`src/gpg-common.h:206-210, 354`; `src/gpg-common.c:387-392`), with the minor edge case that bare `--trusted-key` without an argument hits `opt == '?'` in `getopt_long` (`src/gpg-common.c:358-361`) and exits `1` with `option '--trusted-key' requires an argument` on the client (silent on the server due to `opterr = 0` at `src/gpg-common.c:348`).

5. **Sentences 5 & 6:** *"Add src/test_trust_options.py, run by \"make -C src check\". It starts gpg-server with real GnuPG and a temporary backend GNUPGHOME, sends --trusted-key both through gpg-client and straight to gpg-server (as a client that skips gpg-client's checks would), and checks that a later --verify of a third-party signature still reports TRUST_UNDEFINED."*
   - **Status:** **Supported by the file and logs (`10-trusted-key-test-on-v2.0.88.log`, `11-trusted-key-test-on-commit1.log`)**, except that the `via_client=True` path does not actually isolate `gpg-client` from `gpg-server` (see Section `(c)` below).

---

### Commit 2 (`e6beabf` — *"Allow only always, direct and auto as --trust-model"*)

1. **Sentence 1:** *"A trust model chosen with --trust-model can change state in the backend that later requests use:"*
   - **Status:** **Supported.**

2. **Bullet 1, Sentence 1:** *"- pgp and classic: if the model differs from the one stored in the backend's trustdb.gpg (pgp in a new trustdb), GnuPG checks the trustdb and stores the requested model."*
   - **Status:** **Overstated / missing conditions.**
   - **Evidence:** `init_trustdb()` only sets `pending_check_trustdb = 1` in memory when `!tdbio_db_matches_options()` (`trustdb.c:671-672`, `tdbio.c:862-893`). GnuPG checks the trustdb (`validate_keys()`) and writes the model via `tdbio_update_version_record()` (`trustdb.c:2460`, `tdbio.c:554-580`) **only if** the command calls `check_trustdb_stale()` (`keylist.c:193, 217, 1432, 2284` or `trustdb.c:1276`) **and** `--no-auto-check-trustdb` is not set (`trustdb.c:1212-1223`). Commands like `--export`, `--export-ownertrust`, `--list-config`, `-c`, `--store`, or `-s` do not change an existing `trustdb.gpg` (though if `trustdb.gpg` did not exist yet, `init_trustdb(ctrl, 0)` creates it storing `pgp` or `classic` at `tdbio.c:606-607`).
   - **Corrected wording:** *"- pgp and classic: if trustdb.gpg does not exist yet, or if the model differs from the one stored in trustdb.gpg (pgp in a new trustdb) and the command checks trustdb staleness (such as -k, --verify, or -e) without --no-auto-check-trustdb, GnuPG stores the requested model in trustdb.gpg."*

3. **Bullet 1, Sentence 2:** *"Later requests without --trust-model use auto, the default when the backend's gpg.conf does not set trust-model, and auto takes the stored model."*
   - **Status:** **Supported** (`gpg.c:2502`, `trustdb.c:640-656`).

4. **Bullet 1, Sentence 3:** *"So one request with classic switches a default backend to the classic model, and one with pgp switches a backend whose owner chose classic to pgp."*
   - **Status:** **Wrong when the owner chose `classic` in `gpg.conf`; missing command/check conditions.**
   - **Evidence:** If the backend owner chose `classic` by putting `trust-model classic` in `gpg.conf`, later requests *without* `--trust-model` do **not** use `auto`—they read `trust-model classic` from `gpg.conf` (and switch `trustdb.gpg` back to `classic` on the next check). A `--trust-model pgp` request persistently switches later requests without `--trust-model` only when the owner stored `classic` in `trustdb.gpg` (e.g., `gpg --trust-model classic --check-trustdb`, as in `test_022`) *without* setting `trust-model` in `gpg.conf` (or if a later request explicitly passes `--trust-model auto` before a default request runs).
   - **Corrected wording:** *"So one such request with classic switches a default backend to the classic model, and one with pgp switches a backend whose trustdb.gpg stores classic (without trust-model classic in gpg.conf) to pgp."*

5. **Bullet 2:** *"- tofu and tofu+pgp: GnuPG creates tofu.db in the backend's GNUPGHOME."*
   - **Status:** **Overstated (needs validity/encryption path) and incomplete (omits `trustdb.gpg` and existing-`tofu.db` writes).**
   - **Evidence:** `opendbs()` (`tofu.c:942-952`) is only called when key/UID validity is evaluated (`trustdb.c:1287-1399`) or encryption is registered (`pkclist.c:1364-1375`), not on e.g. `--export` or an empty keyring; when `tofu.db` already exists, `tofu`/`tofu+pgp` record bindings and signature/encryption counts in `tofu.db` unless `--dry-run` (`tofu.c:1108-1145`); and in `trustdb.gpg`, `tdbio_db_matches_options()` (`tdbio.c:882-883`) and `tdbio_update_version_record()` (`tdbio.c:561-574`) treat `tofu`/`tofu+pgp` as `pgp`, so on a backend storing `classic` they **also overwrite `trustdb.gpg`'s stored model with `pgp`** (and `tofu` clears all non-UTK `RECTYPE_VALID` records via `reset_trust_records()` + `goto leave` at `trustdb.c:2227, 2279-2280`).
   - **Corrected wording:** *"- tofu and tofu+pgp: when a command evaluates key validity or encrypts, GnuPG creates tofu.db in the backend's GNUPGHOME (and records bindings/statistics in it unless --dry-run is given); if a trustdb check runs, they also rewrite a classic trustdb.gpg to pgp (and tofu clears non-ultimately-trusted cached validities)."*

6. **Paragraph 2, Sentence 1:** *"always, direct and auto stay allowed, because they only change how the current request computes validity: auto takes the model stored in trustdb.gpg, so it cannot change it, and with always and direct GnuPG does not run the trustdb check that stores the model (init_trustdb() and check_trustdb_stale() in GnuPG's g10/trustdb.c run it only for pgp, classic, tofu and tofu+pgp)."*
   - **Status:** **Multiple wrong / overstated claims.**
   - **Evidence:**
     1. `direct` and `auto` do **not** always leave backend state untouched: if `trustdb.gpg` is absent, both pass `level = 1` at `gpg.c:4375` and create `trustdb.gpg` storing `TM_PGP` (`trustdb.c:624`, `tdbio.c:606-609, 717-757`); only `always` passes `level = 0`.
     2. `auto` **does** run the `TM_PGP`/`TM_CLASSIC` code in `init_trustdb()` (`trustdb.c:663-673`) and `tdb_check_trustdb_stale()` (`trustdb.c:1201-1225`) after resolving `opt.trust_model = tdbio_read_model()` at `trustdb.c:644`. If the backend's `gpg.conf` set `trust-model always` or `direct`, passing `--trust-model auto` overrides `gpg.conf` and can run `verify_own_keys()` and `validate_keys()` + `tdbio_update_version_record()` (`trustdb.c:2460`), writing `gpg.conf` WoT parameters, `trusted-key` entries, and `RECTYPE_VALID` records into `trustdb.gpg` (and on a legacy GnuPG 2.1 `trustdb.gpg` with `TM_TOFU`/`TM_TOFU_PGP`, `auto` can create `tofu.db` and rewrite `vr.r.ver.trust_model` to `TM_PGP`).
     3. Function citation errors: `check_trustdb_stale()` is in `g10/trust.c:301` (wrapping `tdb_check_trustdb_stale()` in `g10/trustdb.c:1192`), and `init_trustdb()` (`g10/trustdb.c:612-676`) never runs the trustdb check—it only sets `pending_check_trustdb = 1` (`trustdb.c:672`).
   - **Corrected wording:** *"always, direct and auto stay allowed: none of them opens tofu.db or changes the pgp/classic model stored in an existing GnuPG 2.4 trustdb.gpg. With always, GnuPG neither creates nor updates trustdb.gpg (gpg.c:4375); with direct, GnuPG creates a default trustdb.gpg if none exists yet, but init_trustdb() and tdb_check_trustdb_stale() in g10/trustdb.c skip ownertrust sync and key validation; auto resolves to the model stored in trustdb.gpg (creating a default pgp trustdb.gpg if missing), matching a request without --trust-model when gpg.conf does not set trust-model (note that if gpg.conf sets trust-model always or direct, --trust-model auto overrides it for that request and may run a pending trustdb check)."*

7. **Paragraph 2, Sentence 2:** *"--always-trust, which is the same as \"--trust-model always\", is unchanged."*
   - **Status:** **Supported** (`gpg.c:2196-2197, 3030`; `src/gpg-common.h:136`).

8. **Paragraph 3, Sentences 1 & 2:** *"Reject every other value with \"Forbidden --trust-model value: ...\". GnuPG accepts model names in any case; the comparison here is exact, so \"CLASSIC\" is rejected as well."*
   - **Status:** **Supported** (`src/gpg-common.c:437-440`; `gpg.c:2192-2207` uses `ascii_strcasecmp`). Note `errx(1, ...)` prepends `<progname>: `, and exact `strcmp` also rejects uppercase `"ALWAYS"`, `"DIRECT"`, and `"AUTO"`.

9. **Paragraph 4:** *"Extend src/test_trust_options.py: each rejected model is sent straight to gpg-server (classic also through gpg-client), and a later request checks that the stored model is unchanged or that no tofu.db was created; for always, direct and auto, --verify still works and leaves trustdb.gpg unchanged."*
   - **Status:** **Supported by `src/test_trust_options.py` and `22-all-tests-on-commit2.log`**, modulo the `via_client=True` defect in `test_025` (Section `(c)`).

---

### New Comment in `src/gpg-common.c:435-439`

Current comment:
```c
            // Allow only models that leave the backend's trust state
            // alone: "auto" uses the model stored in trustdb.gpg, and
            // with "always" and "direct" GnuPG skips the trustdb check
            // that stores the model.  pgp and classic can change the
            // stored model, and tofu and tofu+pgp create tofu.db.
```
- **Issues:** Same overstatements as Commit 2 above: (1) `"direct"` and `"auto"` create `trustdb.gpg` if missing, and `"auto"` can run a pending/mismatched trustdb check (for instance overriding `trust-model direct`/`always` in `gpg.conf`); (2) `tofu` and `tofu+pgp` only create/update `tofu.db` when validity/encryption runs, and they can also overwrite `classic` with `pgp` in `trustdb.gpg`.
- **Corrected comment:**
```c
            // Allow only models that cannot switch the model in an
            // existing trustdb.gpg or open tofu.db: "auto" uses the
            // model already in trustdb.gpg, and "always" and "direct"
            // skip tdb_check_trustdb_stale().  pgp, classic, tofu and
            // tofu+pgp can rewrite the stored model, and tofu and
            // tofu+pgp create or update tofu.db.
```

---

## (b) Audit of Remaining Options in `gpg_allowed_options[]` (`src/gpg-common.h`)

Checked all 94 entries in `gpg_allowed_options[]` (plus `allowed_list_options[]`, `allowed_verify_options[]`, `allowed_export_options[]`, and the no-command `proc_packets()` path in `mainproc.c:1650-1755`) against `gpg.c`:

- **No remaining option allows a client to inject `--trusted-key` ownertrust, select `pgp`/`classic`/`tofu`/`tofu+pgp`, or mutate trustdb parameters:**
  - Ownertrust/key-mutation commands and options (`--import`, `--import-ownertrust`, `--edit-key`, `--quick-set-ownertrust`, `--check-trustdb`, `--update-trustdb`, `--tofu-policy`, `--force-ownertrust`, `--completes-needed`, `--marginals-needed`, `--max-cert-depth`, `--min-cert-level`, `--trustdb-name`, `--auto-key-import`, `--auto-key-retrieve`) are absent from `gpg_allowed_options[]` (and `gpg-server.c:80` passes `--disable-dirmngr`).
  - Compliance flags (`--gnupg`, `--openpgp`, `--pgp6`, `--pgp7`, `--pgp8`, `--rfc2440`, `--rfc4880` in `gpg.c:2265-2325`) do not touch `opt.trust_model` or `marginals`/`completes`/`max_cert_depth`/`min_cert_level`.
  - `--no-auto-check-trustdb` (`gpg.c:3584`, `trustdb.c:1212`) only suppresses automatic `validate_keys()` for the current process without writing to `trustdb.gpg`.
  - Feeding a public/secret key or ring-trust packet to `gpg` with no command option (`gpg.c:5466-5502` -> `proc_packets()` in `mainproc.c:1318-1403, 2627-2637`) only lists packets; standalone revocations (`sig_class == 0x20`) are rejected with `"use \"gpg --import\" to apply"` (`mainproc.c:1231-1235`).
- **One residual nuance via `--trust-model auto` itself (already noted in `(a)`):** if a backend owner configured `trust-model direct` or `trust-model always` in `gpg.conf`, `--trust-model auto` remains allowed and lets a client override `gpg.conf` back to `TM_AUTO` -> `trustdb.gpg`'s model, which can create `trustdb.gpg` or run a pending `verify_own_keys()`/`validate_keys()` update on `trustdb.gpg`. (And separate from `gpg_allowed_options[]`, `qubes.GpgImportKey` runs `/usr/bin/gpg2 --no-tty --import` under its own qrexec policy.)

---

## (c) Soundness of `src/test_trust_options.py`

1. **CRITICAL TEST DEFECT — `test_012_trusted_key_via_client` and `test_025_trust_model_via_client` can pass by accident when `gpg-client` does not reject the option:**
   - `self.client()` (`src/test_trust_options.py:99-107`) sets `QREXEC_CLIENT_PATH=self.stub`, where `self.stub` `exec`s `gpg-server` (`lines 86-92`).
   - In `gpg-common.c:354`, `ioctl(2, is_client ? FIONCLEX : FIOCLEX)` leaves fd 2 (`stderr`) open across `exec` on the client side, so `self.stub` / `gpg-server` inherits `gpg-client`'s `stderr` pipe.
   - If `gpg-client` fails to reject `--trusted-key` or `--trust-model classic` (for example, when running **unpatched `v2.0.88` `gpg-client`** against **patched `e6beabf` `gpg-server`**), `gpg-client` contacts `self.stub`, `gpg-server` writes `"Forbidden option: --trusted-key\n"` or `"gpg-server: Forbidden --trust-model value: classic\n"` to the shared `stderr` and exits `1`, `gpg-client` sees `EOF` (`multiplex.c:94-96`), writes `"EOF\n"`, and exits `1`.
   - `assert_rejected()` (`lines 157-173`) checks only `status == 1`, `message in errors` (substring match), and `later_state() == expected`—**all three succeed (`Ran 11 tests ... OK` verified with `v2.0.88`'s `gpg-client` + `e6beabf`'s `gpg-server`)**, directly contradicting `test_012`'s docstring (`"gpg-client rejects --trusted-key before contacting the backend"`).
   - **Fix:** For `via_client=True`, set `QREXEC_CLIENT_PATH` to a stub that records/fails if executed (e.g., writes `"BACKEND_CONTACTED"` to stderr and exits `99`), and assert `"BACKEND_CONTACTED" not in errors` (and optionally `"gpg-client: "` for `errx` messages).

2. **All server-side rejection tests (`test_010`, `test_011`, `test_020`..`test_024`) fail on unpatched code for the stated reason:**
   - Verified in `10-trusted-key-test-on-v2.0.88.log`, `20-all-tests-on-v2.0.88.log`, and `21-all-tests-on-commit1.log`: on unpatched code, exit status is `0`, the `"Forbidden ..."` message is absent, and the observable backend state actually changes (`TRUST_UNDEFINED` -> `TRUST_ULTIMATE`, `pgp` <-> `classic`, or `no tofu.db` -> `tofu.db created`), and on patched code `gpg-server` exits `1` before `execv`ing `gpg`.

3. **Minor gap in `test_030_allowed_trust_models` (`lines 249-270`):**
   - It checks `[GNUPG:] GOODSIG`, which is emitted for any cryptographically valid signature regardless of trust model; it does not check the model-specific trust output (`always` emits no `TRUST_*` line; `direct` emits `TRUST_UNDEFINED 0 direct`; `auto` emits `TRUST_UNDEFINED 0 pgp`). Also, because `setUpClass` already created and checked `trustdb.gpg`, `before == after` here does not test the missing- or stale-`trustdb.gpg` cases noted in `(a)`.

---

## (d) Regressions

1. **DEFINITE IN-REPO TEST REGRESSION — Commit `e6beabf` breaks `TC_00_Direct.test_080_option_parser` in `tests/splitgpg/tests.py`:**
   - `test_080_option_parser` (`tests/splitgpg/tests.py:573-618`) runs `qubes-gpg-client <opt> --garbage-1 --garbage-2` for every option in `gpg --dump-options`.
   - On `v2.0.88` and `2418209`, `--trust-model` consumed `--garbage-1` and `getopt_long` failed on `--garbage-2` with `unrecognized option '--garbage-2'`. On `e6beabf`, `parse_options()` exits early on `--garbage-1` with:
     `qubes-gpg-client: Forbidden --trust-model value: --garbage-1\n`
   - `_check_if_options_takes_argument()` (`tests/splitgpg/tests.py:553-566`) has explicit special cases for `--list-options`, `--verify-options`, and `--export-options`, but `e6beabf` did **not** add one for `--trust-model`, causing `self.fail("qubes-gpg-client --trust-model have not complained about --garbage options: ...")` (reproduced directly against `e6beabf`).

2. **Client-facing behavioral regressions:**
   - **Tools/scripts passing `--trusted-key <KEYID>`** (e.g., `duplicity` when encrypting without `--always-trust`, legacy Enigmail setups, or verification scripts pinning a key ID via `--trusted-key` instead of trusting all keyring keys via `--always-trust`) now fail with `Forbidden option: --trusted-key`. This is inherent to fixing `--trusted-key` unless split-gpg emulated per-request ephemeral trust, and should be noted in release/commit notes.
   - **Clients passing `--trust-model pgp` explicitly** (even though `pgp` is already the default backend's model and would be a no-op on a default `trustdb.gpg`) or **uppercase/mixed-case `--trust-model ALWAYS` / `DIRECT` / `AUTO`** (accepted by GnuPG's `ascii_strcasecmp` at `gpg.c:2196-2207`) are now rejected. Case-folding or `strcasecmp` for `"always"`, `"direct"`, `"auto"` (matching `src/gpg-list-options.c:130`) would avoid breaking uppercase callers unnecessarily.

---

## (e) Patch Minimality and Commit Split

- **Commit split is conceptually right:** Separating removal of `--trusted-key` (`2418209`) from value filtering on `--trust-model` (`e6beabf`) cleanly isolates two distinct option policies (one behavior per commit, each building and testable on its own).
- **Code change is minimal**, with two missing pieces that belong in `e6beabf`:
  1. Updating `_check_if_options_takes_argument()` in `tests/splitgpg/tests.py` for `option == "--trust-model"` in `e6beabf` so the existing Qubes test suite does not break.
  2. Fixing `via_client=True` in `src/test_trust_options.py` (in `2418209`, inherited by `e6beabf`) so `test_012` and `test_025` actually fail if `gpg-client` contacts the backend stub.
  3. *(Optional/minor)* Documenting the `always`/`direct`/`auto` restriction under `--trust-model` in `doc/qubes-gpg-client.rst` (following the precedent of `cd219e3` for `--ignore-time-conflict`).

VERDICT: CHANGES-NEEDED
