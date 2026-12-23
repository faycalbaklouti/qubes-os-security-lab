# Findings: Q44-G-0165

## LEAD Q44-G-0165-01 | qubes-app-linux-split-gpg/src/gpg-common.c:366 | `--trusted-key` allowed by `parse_options`, enabling persistent VaultVM `trustdb.gpg` poisoning

- **Trust boundary & call chain:** `guest (client AppVM) -> VaultVM`
  - `qubes-app-linux-split-gpg/qubes.Gpg.service:40` invokes `/usr/lib/qubes-gpg-split/gpg-server /usr/bin/gpg2 "$QREXEC_REMOTE_DOMAIN"`
  - `qubes-app-linux-split-gpg/src/gpg-server.c:38-57` reads `command_hdr` from qrexec stdin and splits it into `untrusted_remote_argv`
  - `qubes-app-linux-split-gpg/src/gpg-server.c:64` calls `parse_options(remote_argc, untrusted_remote_argv, ...)`
  - `qubes-app-linux-split-gpg/src/gpg-common.c:366-374` checks `opt` against `gpg_allowed_options[]` (defined at `qubes-app-linux-split-gpg/src/gpg-common.h:124-221`, containing `opt_trusted_key` at `:209`)
  - `qubes-app-linux-split-gpg/src/gpg-server.c:76,92` copies `untrusted_remote_argv[1..]` into `remote_argv[6..]` and invokes `prepare_pipes_and_run` -> `execv("/usr/bin/gpg2", remote_argv)` (`gpg-common.c:552`).

- **Attacker control, vulnerable code, and impact:**
  - The client AppVM controls all arguments in `untrusted_remote_argv[1..]`, including passing `--trusted-key <long-key-id>` alongside any allowed command (such as `-k`).
  - Vulnerable code (`qubes-app-linux-split-gpg/src/gpg-common.c:366-374` and `qubes-app-linux-split-gpg/src/gpg-common.h:208-209`):
    ```c
    /* gpg-common.c:366-374 */
        while (gpg_allowed_options[i]) {
            if (gpg_allowed_options[i] == opt) {
                ok = 1;
                break;
            }
            i++;
        }
        if (!ok) {
    ```
    ```c
    /* gpg-common.h:208-209 */
        opt_trust_model,
        opt_trusted_key,
    ```
  - GnuPG treats `--trusted-key` as a persistent trust assignment, writing ultimate ownertrust for that key into the VaultVM's `~/.gnupg/trustdb.gpg`. Subsequent signature verifications by any other client AppVM or the VaultVM user report that key (and keys it signs) as `TRUST_ULTIMATE`, persisting across requests and reboots.

- **Preconditions under Qubes OS defaults & unverified assumptions:**
  - Classic Split GPG (`qubes.Gpg`) is opt-in on Qubes OS 4.3/4.4 (`rpm_spec/gpg-split-dom0.spec.in:51-54` installs no default `qubes.Gpg` policy on Fedora > 32); an administrator must have configured a `qubes.Gpg` policy allowing the compromised client AppVM to call the VaultVM, and the VaultVM user must approve access (cached for `QUBES_GPG_AUTOACCEPT=300` seconds by `qubes.Gpg.service:21-38`).
  - The attacker's target public key must already be present in the VaultVM's public keyring (e.g., previously imported or received via `qubes.GpgImportKey`).

- **Decisive verification observation:**
  - On a VaultVM keyring containing an untrusted third-party public key (`TRUST_UNDEFINED`), invoking `gpg-server` with `--trusted-key <keyid> -k` should be rejected (`Forbidden option: --trusted-key`) and leave the VaultVM's `trustdb.gpg` and subsequent `--verify` trust status unchanged (`TRUST_UNDEFINED`); currently it succeeds and permanently upgrades subsequent `--verify` status for other clients to `TRUST_ULTIMATE`.

- **Duplicate check:**
  - **Already reported, unfixed in `r44` (`2.0.89`).** Tracked in `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/advisories/02-outside-threat-model-worth-fixing/07-LOW-split-gpg-vault-crash-and-trust-poisoning.md`, filed upstream as `QubesOS/qubes-issues#11398` and open PR `QubesOS/qubes-app-linux-split-gpg#125` (`[open/sec:low] Disallow --trusted-key`).

- **Comparison with `r43`:**
  - `qubes-app-linux-split-gpg` is absent from `/srv/lanes/qubeswave/trees/r43` (which contains 11 core/GUI/USB/stubdom repos), and `r43-delta.tsv` has no entries for this repo; per `ADV:07`, the same option is present in shipped R4.3 `qubes-gpg-split` `2.0.87`.

- **Cross-repo variant check:**
  - `qubesidx.py similar -k 8 r44:qubes-app-linux-split-gpg/src/gpg-common.c:parse_options`: checked `gpg-common.h:<header-defs>` (defines `opt_trusted_key` at `:209`), `gpg-client-wrapper:<script-main>` (forwards `--trusted-key` at `:275`), `gpg-common.c:handle_opt_verify`, `gpg-list-options.c:fixup_option_list` / `read_option`, `gpg-server.c:main`, `xside.c:parse_cmdline` (no GPG options).
  - `qubesidx.py query --tree r44 -k 8 "gpg option allowlist trusted-key trust-model filter"`: checked `qubes-app-linux-split-gpg2/splitgpg2/__init__.py:command_OPTION` (`:715-755`) and `command_HAVEKEY`/`command_GENKEY`/`command_READKEY`; `split-gpg2` proxies Assuan `gpg-agent` commands rather than `gpg` CLI options, so it has no `--trusted-key` variant.

- **Confidence:** `high` — `opt_trusted_key` is unconditionally present in `gpg_allowed_options[]`, accepted by `parse_options`, and forwarded verbatim to `gpg2`.

---

## LEAD Q44-G-0165-02 | qubes-app-linux-split-gpg/src/gpg-common.c:404 | `--trust-model` argument is unfiltered in `parse_options`, allowing persistent VaultVM `trustdb.gpg` model rewrites and `tofu.db` writes

- **Trust boundary & call chain:** `guest (client AppVM) -> VaultVM`
  - `qubes-app-linux-split-gpg/qubes.Gpg.service:40` -> `gpg-server.c:38-57` -> `gpg-server.c:64` (`parse_options`)
  - `qubes-app-linux-split-gpg/src/gpg-common.c:366-374` accepts `opt_trust_model` (`gpg-common.h:208, 346`), and `gpg-common.c:404-433` applies no argument check to `opt_trust_model`
  - `qubes-app-linux-split-gpg/src/gpg-server.c:76,92` -> `gpg-common.c:552` (`execv("/usr/bin/gpg2", remote_argv)`).

- **Attacker control, vulnerable code, and impact:**
  - The client AppVM controls the value passed to `--trust-model <model>` (e.g., `classic`, `pgp`, `tofu`, `tofu+pgp`).
  - Vulnerable code (`qubes-app-linux-split-gpg/src/gpg-common.h:208,346` and `qubes-app-linux-split-gpg/src/gpg-common.c:404-433`):
    ```c
    /* gpg-common.h:208, 346 */
        opt_trust_model,
    ...
        {"trust-model", 1, 0, opt_trust_model},
    ```
    ```c
    /* gpg-common.c:423-434 (no branch validates opt_trust_model) */
            } else if (opt == 'o') {
                if (strcmp(optarg, "-") != 0) {
                    fprintf(stderr, "Only '-' argument supported for --output option\n");
                    exit(1);
                }
            } else if (opt == opt_list_options) {
                sanitize_option_list(allowed_list_options, "list");
            } else if (opt == opt_verify_options) {
                sanitize_option_list(allowed_verify_options, "verify");
            } else if (opt == opt_export_options) {
                sanitize_option_list(allowed_export_options, "export");
            }
        }
    ```
  - Under GnuPG 2.4.4, passing `--trust-model classic` or `--trust-model pgp` (with e.g. `-k`) permanently overwrites the trust-model byte (`trustdb.gpg` version record byte 8: `1` <-> `0`) and rebuilds the VaultVM's `trustdb.gpg`. Because GnuPG defaults to `--trust-model auto` (adopting the model recorded in `trustdb.gpg`), every subsequent request from other client AppVMs or the VaultVM user inherits the attacker-chosen model (enabling or disabling OpenPGP trust-signature `tsig` chains). Passing `--trust-model tofu` or `--trust-model tofu+pgp` (with e.g. `--verify`) creates and persistently writes to `~/.gnupg/tofu.db` in the VaultVM, injecting TOFU bindings/statistics into the VaultVM state.

- **Preconditions under Qubes OS defaults & unverified assumptions:**
  - Same opt-in classic Split GPG preconditions as `Q44-G-0165-01` (non-default `qubes.Gpg` policy and user approval / 300s autoaccept window).
  - Security impact of `classic`/`pgp` switching depends on whether the VaultVM relies on `classic` (ignoring `tsig`) or `pgp` (honoring `tsig`); `tofu.db` pollution impacts vaults or clients using TOFU models.

- **Decisive verification observation:**
  - Against a VaultVM keyring with an existing `trustdb.gpg`, verify that passing `--trust-model classic`, `--trust-model pgp`, `--trust-model tofu`, or `--trust-model tofu+pgp` through `gpg-server` is rejected (only non-mutating values such as `always`/`direct`/`auto`, or disallowing `--trust-model` altogether) and neither alters byte 8 of `trustdb.gpg` nor creates/modifies `tofu.db`. Currently `--trust-model classic` rewrites `trustdb.gpg[8]` from `1` to `0` and `--trust-model tofu --verify` creates and populates `tofu.db`.

- **Duplicate check:**
  - **Partially tracked in local tracker, NOT covered by open upstream PR `#125`, unfixed in `r44` (`2.0.89`).** Mentioned in `/srv/lanes/qubeswave/ref/tracker/advisories/02-outside-threat-model-worth-fixing/07-LOW-split-gpg-vault-crash-and-trust-poisoning.md` and local `patches/qubes-app-linux-split-gpg.patch`, whereas open PR `QubesOS/qubes-app-linux-split-gpg#125` (`QubesOS__qubes-app-linux-split-gpg__125.diff`) removes only `opt_trusted_key` and leaves `opt_trust_model` unrestricted.

- **Comparison with `r43`:**
  - `qubes-app-linux-split-gpg` is absent from `/srv/lanes/qubeswave/trees/r43`; per `ADV:07`, the same unrestricted `opt_trust_model` exists in shipped R4.3 `qubes-gpg-split` `2.0.87`.

- **Cross-repo variant check:**
  - Checked the same `qubesidx.py similar` (`parse_options`) and `qubesidx.py query` (`gpg option allowlist trusted-key trust-model filter`) hits as `Q44-G-0165-01`: `gpg-common.h:208,346` allows `opt_trust_model`, `gpg-client-wrapper:274` forwards `--trust-model`, and `split-gpg2` (`splitgpg2/__init__.py:command_OPTION`) proxies only `gpg-agent` Assuan options with no `--trust-model` equivalent.

- **Confidence:** `high` — confirmed in source (`gpg-common.h:208`, `gpg-common.c:404-433`) and observed directly against local GnuPG 2.4.4 (`trustdb.gpg[8]` rewrite and `tofu.db` creation/write).
