# Findings for Chunk `Q44-G-0166`

Audited files (`r44`, `qubes-app-linux-split-gpg` version `2.0.89`):
- `qubes-app-linux-split-gpg/src/gpg-common.h:1-383` (`<header-defs>`) -> **2 leads** (both already documented in tracker/upstream, still unpatched in `r44`)
- `qubes-app-linux-split-gpg/src/gpg-list-options.c:1-256` (12 functions) -> **0 leads** (all clean)

---

## LEAD Q44-G-0166-01 | qubes-app-linux-split-gpg/src/gpg-common.h:209 | `gpg_allowed_options` permits `--trusted-key`, allowing a frontend qube to persistently mark any vault keyring key as ultimately trusted

- **Trust boundary & call chain:** `guest -> VaultVM` (compromised Split GPG frontend qube attacking the backend VaultVM over the `qubes.Gpg` qrexec service).
  - `qubes-app-linux-split-gpg/qubes.Gpg.service:40` invokes `/usr/lib/qubes-gpg-split/gpg-server /usr/bin/gpg2 "$QREXEC_REMOTE_DOMAIN"`.
  - `qubes-app-linux-split-gpg/src/gpg-server.c:38-60` reads `struct command_hdr untrusted_hdr` from qrexec stdin and splits `untrusted_hdr.command` into `untrusted_remote_argv`.
  - `qubes-app-linux-split-gpg/src/gpg-server.c:64` calls `parse_options(remote_argc, untrusted_remote_argv, ...)`.
  - `qubes-app-linux-split-gpg/src/gpg-common.c:353-394` parses options via `getopt_long(..., gpg_long_options, ...)` and checks `opt` against `gpg_allowed_options[]` (`src/gpg-common.h:209`, `:361`).
  - `qubes-app-linux-split-gpg/src/gpg-server.c:76-94` copies the validated argv into `remote_argv` and calls `prepare_pipes_and_run` -> `execv("/usr/bin/gpg2", remote_argv)` (`src/gpg-common.c:538`).

- **Attacker-controlled input & vulnerable code:**
  The frontend qube directly controls the argv elements serialized in `command_hdr.command` (up to `COMMAND_MAX_LEN` = 1024 bytes), including `--trusted-key` and its `<keyid|fingerprint>` argument.

  `qubes-app-linux-split-gpg/src/gpg-common.h:207-210`:
  ```c
      opt_throw_keyids,
      opt_trust_model,
      opt_trusted_key,
      opt_try_all_secrets,
  ```

  `qubes-app-linux-split-gpg/src/gpg-common.h:359-362`:
  ```c
      {"throw-keyids", 0, 0, opt_throw_keyids},
      {"trust-model", 1, 0, opt_trust_model},
      {"trusted-key", 1, 0, opt_trusted_key},
      {"try-secret-key", 1, 0, opt_try_secret_key},
  ```

  Because `opt_trusted_key` is in `gpg_allowed_options[]` and `parse_options()` performs no restriction on it, `gpg-server` passes `--trusted-key <keyid>` straight to `gpg2` in the VaultVM. GnuPG does not treat `--trusted-key` as purely ephemeral: it records ultimate trust for that key in the VaultVM's persistent `~/.gnupg/trustdb.gpg`. Thereafter, signatures made by that key are reported as `TRUST_ULTIMATE` (and keys certified by it gain transitive Web-of-Trust validity) for all other client qubes sharing the VaultVM and across reboots, even without `--trusted-key` being passed again. Note also that the planted key does not appear in `gpg --export-ownertrust` and is not cleared by `gpg --batch --update-trustdb`.

- **Preconditions under Qubes OS defaults & unverified assumptions:**
  - Classic Split GPG (`qubes.Gpg`) must be configured by the user with a dom0 qrexec policy permitting the attacker qube to call `qubes.Gpg` on the VaultVM. Under Qubes OS 4.3/4.4 defaults, `qubes-gpg-split-dom0` does not install a default `qubes.Gpg` policy (`rpm_spec/gpg-split-dom0.spec.in:51-54` installs `qubes.Gpg.policy` only for Fedora <= 32).
  - The user must have approved the client qube's access to the VaultVM (either via `qubes.Gpg.service:36` zenity confirmation, which remains cached for `QUBES_GPG_AUTOACCEPT`, default 300 s, or via a custom auto-accept setting).
  - The target public key must already exist in the VaultVM's keyring (for example, previously imported via `qubes.GpgImportKey` or normal mail use).
  - Because dom0/VaultVM confirmation prompts do not display the GnuPG options in a request, a user approving a routine client request cannot distinguish a `--trusted-key` invocation from a normal signing or verification request.
  - This session performed source review only (no live test executed here); live end-to-end reproduction on Qubes OS 4.3.2 with GnuPG 2.4.9 and `qubes-gpg-split` 2.0.87 / 2.0.89 is already recorded in `ref/tracker/advisories/02-outside-threat-model-worth-fixing/07-LOW-split-gpg-vault-crash-and-trust-poisoning.md`.

- **Decisive observation for verification:**
  In a VaultVM keyring holding an untrusted third-party public key (baseline verification from a second client qube emits `[GNUPG:] TRUST_UNDEFINED`), observe that after the first client qube sends a `qubes.Gpg` request containing `--trusted-key <keyid>`, a subsequent `--verify` call from the second client qube (without `--trusted-key`) changes from `TRUST_UNDEFINED` to `TRUST_ULTIMATE` before the fix; after removing `opt_trusted_key` from `gpg_allowed_options[]`, the `--trusted-key` request exits non-zero with `Forbidden option: --trusted-key` and the second client qube's verification remains `TRUST_UNDEFINED`.

- **Duplicate check (`history.tsv` and `ref/tracker/`):**
  **Already reported (open upstream, still unpatched in `r44` v2.0.89).**
  - `history.tsv`: `ADV:07-LOW-split-gpg-vault-crash-and-trust-poisoning`, `QubesOS/qubes-issues#11398` (`[open/sec:low] A Split GPG client can make the backend trust any key in its keyring for all clients`), `QubesOS/qubes-app-linux-split-gpg#125` (`[open/sec:low] Disallow --trusted-key`).
  - `ref/tracker/`: `advisories/02-outside-threat-model-worth-fixing/07-LOW-split-gpg-vault-crash-and-trust-poisoning.md`, `audit/phase2/split-gpg.md` (F2), `patches/qubes-app-linux-split-gpg.patch`, and `work/SPLIT-GPG-11398-PR/`.

- **`r43` comparison:**
  `/srv/lanes/qubeswave/trees/r43/` does not include `qubes-app-linux-split-gpg` (the `r43` snapshot contains 11 repos and omits `qubes-app-linux-split-gpg`, `qubes-app-linux-split-gpg2`, and `qubes-app-linux-input-proxy`; `r43-delta.tsv` has 0 rows for this repo). However, per `ADV:07`, shipped Qubes 4.3 packages (`qubes-gpg-split` 2.0.87 and upstream 2.0.89) contain the exact same `opt_trusted_key` entry in `gpg_allowed_options[]`.

- **Cross-repo variant check (`qubesidx.py`):**
  - `qubesidx.py similar r44:qubes-app-linux-split-gpg/src/gpg-common.h:<header-defs>`:
    - `r44:qubes-app-linux-split-gpg/src/gpg-common.c:parse_options` (score 0.8436): confirms no secondary check restricts `opt_trusted_key` or `opt_trust_model`.
    - `r44:qubes-app-linux-split-gpg/gpg-client-wrapper:<script-main>` (score 0.7858): forwards `--trusted-key` and `--trust-model` on the client side (`gpg-client-wrapper:274-275`), though the trust boundary is enforced on the server in `gpg-common.h`/`gpg-common.c`.
    - `r44:qubes-app-linux-split-gpg2/splitgpg2/__init__.py:GpgServer.default_options` (score 0.7059): checked lines 574-587; `split-gpg2` proxies Assuan `gpg-agent` commands rather than `gpg` CLI options and only handles `xauthority`, `ttyname`, `ttytype`, `display`, `lc-ctype`, `lc-messages`, `putenv`, `pinentry-mode`, `allow-pinentry-notify`, and `agent-awareness=2.1.0`. No `trustdb.gpg` mutation variant exists in `split-gpg2`.
  - `qubesidx.py query --tree all "GPG option allowlist trusted-key trust-model persistent trustdb modification split-gpg"` and `qubesidx.py query --tree all "option allow-list filter command line arguments untrusted client qube backend"`:
    - Checked `r44:qubes-app-linux-split-gpg2/splitgpg2/__init__.py:GpgServer.command_OPTION` (lines 715-755): enforces strict allow-list with `fake`/`verify` actions on `gpg-agent` Assuan options only; `trustdb.gpg` lives in the frontend under `split-gpg2`, so no equivalent variant exists.
    - Checked other hits (`qubes-core-admin/qubes/api/__init__.py:enforce_arg`, `qubes-gui-daemon/gui-daemon/xside.c:sanitize_string_from_vm`): unrelated domains, no sibling variant.

- **Confidence:** `high` — `opt_trusted_key` is unambiguously present in `gpg_allowed_options[]` at `src/gpg-common.h:209` in `r44` (`qubes-app-linux-split-gpg` 2.0.89), directly reaches `gpg2` in the VaultVM without validation, and persistent cross-client `TRUST_ULTIMATE` poisoning has already been independently verified end to end on Qubes OS 4.3.2.

---

## LEAD Q44-G-0166-02 | qubes-app-linux-split-gpg/src/gpg-common.h:208 | `gpg_allowed_options` permits unrestricted `--trust-model`, allowing a frontend qube to create `tofu.db` or overwrite the VaultVM `trustdb.gpg` trust model

- **Trust boundary & call chain:** `guest -> VaultVM` (compromised Split GPG frontend qube attacking the backend VaultVM over `qubes.Gpg`).
  - `qubes-app-linux-split-gpg/qubes.Gpg.service:40` -> `src/gpg-server.c:38-64` -> `src/gpg-common.c:353-394` (`parse_options` matches `{"trust-model", 1, 0, opt_trust_model}` at `src/gpg-common.h:360` against `gpg_allowed_options[]` at `src/gpg-common.h:208`) -> `src/gpg-server.c:76-94` -> `src/gpg-common.c:538` (`execv("/usr/bin/gpg2", remote_argv)`).

- **Attacker-controlled input & vulnerable code:**
  The frontend qube controls both the presence of `--trust-model` and its arbitrary printable-UTF-8 string argument.

  `qubes-app-linux-split-gpg/src/gpg-common.h:207-210`:
  ```c
      opt_throw_keyids,
      opt_trust_model,
      opt_trusted_key,
      opt_try_all_secrets,
  ```

  `qubes-app-linux-split-gpg/src/gpg-common.h:359-362`:
  ```c
      {"throw-keyids", 0, 0, opt_throw_keyids},
      {"trust-model", 1, 0, opt_trust_model},
      {"trusted-key", 1, 0, opt_trusted_key},
      {"try-secret-key", 1, 0, opt_try_secret_key},
  ```

  `parse_options()` in `src/gpg-common.c:408-434` validates arguments for `--status-fd`, `--logger-fd`, `--attribute-fd`, `--output`, `--list-options`, `--verify-options`, and `--export-options`, but performs no validation on `opt_trust_model`. A frontend qube can therefore pass `--trust-model tofu`, `--trust-model tofu+pgp`, `--trust-model classic`, or `--trust-model pgp`. In GnuPG, `--trust-model tofu` / `tofu+pgp` creates and writes a persistent `~/.gnupg/tofu.db` in the VaultVM (and records `pgp` in `trustdb.gpg`), while `--trust-model classic` or `--trust-model pgp` persistently rewrites the trust model stored in the VaultVM's `~/.gnupg/trustdb.gpg`, affecting subsequent requests from other client qubes (for example, changing whether OpenPGP trust signatures are honored when switching between `classic` and `pgp`).

- **Preconditions under Qubes OS defaults & unverified assumptions:**
  - Same opt-in classic Split GPG preconditions as `Q44-G-0166-01`: non-default `qubes.Gpg` dom0 policy (`rpm_spec/gpg-split-dom0.spec.in:51-54`) and VaultVM user approval (`qubes.Gpg.service:36`).
  - As noted in `ref/tracker/work/SPLIT-GPG-11398-PR/notes/trust-model-note.md`, unlike `--trusted-key`, switching the stored trust model via `--trust-model` has not been demonstrated to make an untrusted key trusted for another client (it changes whether trust signatures are evaluated between `classic` and `pgp`, or creates `tofu.db` which fails closed on conflicts). Furthermore, rejecting `classic`/`pgp` could break legitimate clients that pass `--trust-model pgp` explicitly.

- **Decisive observation for verification:**
  In a VaultVM with a clean `~/.gnupg` (no `tofu.db` and a recorded trust model in `trustdb.gpg`), observe whether a client qube sending `--trust-model tofu` creates `~/.gnupg/tofu.db` in the VaultVM, or whether sending `--trust-model classic` / `--trust-model pgp` persists the altered trust model in `trustdb.gpg` for later requests from a different client qube that does not specify `--trust-model`. After restricting `--trust-model` (e.g., to `always`, `direct`, `auto`, or rejecting persistent-model switches), such requests exit non-zero and leave `trustdb.gpg` and `tofu.db` unchanged.

- **Duplicate check (`history.tsv` and `ref/tracker/`):**
  **Already documented in tracker, intentionally deferred / not submitted upstream, still unpatched in `r44` v2.0.89.**
  - `history.tsv`: `ADV:07-LOW-split-gpg-vault-crash-and-trust-poisoning`.
  - `ref/tracker/`: `advisories/02-outside-threat-model-worth-fixing/07-LOW-split-gpg-vault-crash-and-trust-poisoning.md`, `patches/qubes-app-linux-split-gpg.patch` (commit 2), and `work/SPLIT-GPG-11398-PR/notes/trust-model-note.md` (explicitly noting it was excluded from PR `QubesOS/qubes-app-linux-split-gpg#125` due to lack of demonstrated trust elevation and potential client compatibility impact).

- **`r43` comparison:**
  `qubes-app-linux-split-gpg` is not present in `/srv/lanes/qubeswave/trees/r43/` (11-repo snapshot; `r43-delta.tsv` has 0 rows for this repo). Per `ADV:07`, shipped Qubes 4.3 `qubes-gpg-split` 2.0.87 and upstream 2.0.89 have the same unrestricted `opt_trust_model` entry.

- **Cross-repo variant check (`qubesidx.py`):**
  - Same `qubesidx.py similar` and `qubesidx.py query` runs as `Q44-G-0166-01`:
    - `r44:qubes-app-linux-split-gpg/src/gpg-common.c:parse_options` (score 0.8436): confirms no argument validation on `opt_trust_model`.
    - `r44:qubes-app-linux-split-gpg/gpg-client-wrapper:<script-main>` (score 0.7858): forwards `--trust-model` (`:274`).
    - `r44:qubes-app-linux-split-gpg2/splitgpg2/__init__.py:GpgServer.default_options` (:574-587) and `GpgServer.command_OPTION` (:715-755): Assuan `gpg-agent` proxy only; no `trustdb.gpg` or `tofu.db` options exist in `split-gpg2`.

- **Confidence:** `medium` — persistent VaultVM state modification (`tofu.db` creation and stored `trustdb.gpg` trust-model overwrite) is confirmed in code (`src/gpg-common.h:208`, `:360`) and prior harness runs (`ADV:07`, `trust-model-note.md`), but direct security impact (cross-client trust elevation) has not been demonstrated and upstream submission was deliberately deferred for compatibility/value reasons.
