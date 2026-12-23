# Bug-Class Sweep Checklist: Chunk `Q44-G-0166`

Target files (`r44`, `qubes-app-linux-split-gpg` v2.0.89):
- `qubes-app-linux-split-gpg/src/gpg-common.h:1-383` (`<header-defs>`)
- `qubes-app-linux-split-gpg/src/gpg-list-options.c:1-256` (12 functions)

---

## (a) C memory & integer safety
- **Checked:**
  - `src/gpg-common.h:10-17`: `COMMAND_MAX_LEN` (`1024`), `struct command_hdr { uint32_t len; char command[COMMAND_MAX_LEN]; }` (1028 bytes, no alignment padding), `MAX_FDS` (`16`), `MAX_FD_VALUE` (`1024`). Verified against callers `src/gpg-server.c:24-53` and `src/gpg-common.c:470-476` (`_Static_assert(MAX_FDS > 0 && MAX_FDS < MAX_FD_VALUE)`).
  - `src/gpg-common.h:19-100`: `enum` values start at `257`, avoiding collision with short-option `unsigned char` values (`0..255`), `EOF` (`-1`), `'?'`, and `':'`.
  - `src/gpg-list-options.c:15-64`: `struct lexbuf` pointer invariants (`outbuf <= untrusted_cursor <= end`, `*end == '\0'`), `buf_consume` (`expected != '\0'` prevents advancing past NUL), `buf_put` (`memmove` for overlapping in-place compaction; non-negative pointer deltas asserted before `(size_t)` casts at `:47, :50`), `buf_putc` (`outbuf < untrusted_cursor` checked at `:62`; manually verified across all 5 call sites at `:116, :125, :130, :192, :226` that >=1 byte is always consumed beforehand).
  - `src/gpg-list-options.c:79-111` (`consume_subpacket_number`): `strtol(..., 10)` with `errno = 0`, `endptr == NULL` abort (`:87`), `endptr == last` rejection (`:90`), `errno || n < 1 || n > 127` rejection (`:92`), `snprintf` into `char outbuf[4]` checked `1 <= r <= 3` (`:96-98`), canonical decimal length `r` is always `<= endptr - last` so `buf_put` cannot overflow or trigger an assertion.
  - `src/gpg-list-options.c:136-166` (`read_option`, `find_option`): `uint8_t` casefolding (`|= 0x20` on `'A'..'Z'` only, no signed-char UB); `(int)len` passed to `errx(..., "%.*s", ...)` at `:164, :212, :224` is strictly `< COMMAND_MAX_LEN` (`1024`) on `gpg-server` (no `int` truncation/sign flip); all `errx` calls use fixed literal format strings (no format-string bugs).
  - `src/gpg-list-options.c:237-256` (`sanitize_option_list`): ASCII range check `*untrusted_c < 0x20 || *untrusted_c > 0x7E` handles both signed and unsigned `char`; trailing `memset(buf.outbuf, 0, (size_t)(buf.end - buf.outbuf))` at `:255` cannot underflow and guarantees NUL termination within the original `optarg` string without corrupting adjacent `argv` elements in `untrusted_hdr.command`.
  - Verified `src/Makefile:1`, `rpm_spec/gpg-split.spec.in`, and `debian/rules` do not define `NDEBUG` (and no `assert()` in `gpg-list-options.c` contains side effects or acts as the sole security boundary against untrusted inputs).
- **Found:** Clean. No memory safety, integer overflow/truncation, signedness, format-string, or OOB defects in chunk `Q44-G-0166`.

## (b) Shared memory & double-fetch
- **Checked:**
  - `src/gpg-common.h:12-15` (`struct command_hdr`) and `src/gpg-list-options.c:1-256`: all data arrives over qrexec stdio (`read(0, &untrusted_hdr, sizeof(untrusted_hdr))` into a private stack copy in `src/gpg-server.c:38`) and is parsed in private process memory (`optarg` inside `untrusted_hdr.command`). No vchan rings, Xen grant pages, X11 SHM, or QubesDB/XenStore reads exist in this chunk.
- **Found:** Clean (not applicable; no shared memory or TOCTOU double-fetch surface).

## (c) Path, filename & filesystem safety
- **Checked:**
  - `src/gpg-common.h:108-375`: checked every allowed option and `gpg_commands[]` entry (`:236-254`) for whether GnuPG treats option arguments or positional arguments as filesystem paths in the VaultVM.
  - All 6 `userid_args = true` commands (`-K`, `-k`, `--export`, `--export-ssh-key`, `--fingerprint`, `--list-sigs`) interpret positional arguments as key/user IDs rather than file paths. All 11 `userid_args = false` commands reject non-option arguments on `gpg-server` except a single `"-"` (plus a single `/dev/fd/N` with `N >= 3` for `--verify`, enforced in `gpg-common.c:136-142` and `gpg-server.c:65-72`). `--output`/`-o` is restricted to `"-"` (`gpg-common.c:417-422`). `--photo-viewer=/bin/true` is forced by `gpg-server.c:83`.
  - **Defect in VaultVM `~/.gnupg` state files:** `gpg_allowed_options[]` at `src/gpg-common.h:208-209` permits `opt_trust_model` (`--trust-model`) and `opt_trusted_key` (`--trusted-key`), which cause GnuPG in the VaultVM to persistently write to `~/.gnupg/trustdb.gpg` and create/write `~/.gnupg/tofu.db`.
  - `src/gpg-list-options.c:1-256`: performs no filesystem operations; `show-keyring` (which would print VaultVM keyring paths) is disallowed in `allowed_list_options` (`gpg-common.c:262`) and enforced by `fixup_option_list:210`.
- **Found:** 2 leads in `src/gpg-common.h:208-209` (`Q44-G-0166-01` for `--trusted-key` writing `trustdb.gpg`; `Q44-G-0166-02` for `--trust-model` writing `trustdb.gpg` / creating `tofu.db`).

## (d) Protocol framing & escaping
- **Checked:**
  - `src/gpg-common.h:10-15`: `struct command_hdr` framing (`uint32_t len` + `char command[1024]`). NUL-termination and length validation happen in `gpg-server.c:46-60`.
  - `src/gpg-list-options.c:113-256`: in-place canonicalization of comma/space-delimited GnuPG suboption lists (`--list-options`, `--verify-options`, `--export-options`). Verified that:
    - All bytes `< 0x20` or `> 0x7E` are rejected up front (`:241-245`), eliminating control-character/newline/tab/UTF-8 delimiter smuggling.
    - Every emitted token is an exact lowercase match from the static allow-list (optionally prefixed with `no-`) or a canonical base-10 integer in `1..127` (quoted or single) for `show-sig-subpackets`.
    - `fixup_option_list:231` rejects any non-delimiter trailing character after an option argument (including unquoted trailing quotes like `show-sig-subpackets=1"` or text jammed against a closing quote like `show-sig-subpackets="1"foo`).
    - Output is strictly shorter than or equal to input, NUL-terminated cleanly via `memset` at `:255`, and idempotent on re-parsing.
- **Found:** Clean.

## (e) Command & option injection (Shell/C/Python)
- **Checked:**
  - `src/gpg-common.h:108-375`: cross-checked all 95 allowed long options (`gpg_long_options` filtered by `gpg_allowed_options`) and all 16 short options in `gpg_short_options` (`+bacdekKnN:o:qr:R:stu:`) against `gpg (GnuPG) 2.4.4 --dump-options` and runtime argument-arity probing. Zero `has_arg` mismatches between `gpg-common.h` and `gpg 2.4.4` (including `--output`, `--logger-fd`, `--version`, and all short options + clustered forms).
  - Verified `+` prefix on `gpg_short_options` (`:256`) stops `getopt_long` at the first non-option argument, working with `gpg-common.c:435-446` to forbid `-`-prefixed non-option arguments unless preceded by `--` (which GnuPG also honors as end-of-options).
  - Noted benign minor quirk: `'v'` is in `gpg_allowed_options` (`:122`) and `{"verbose", 0, 0, 'v'}` is in `gpg_long_options` (`:371`), while `'v'` is omitted from `gpg_short_options` (`:256`); this only causes `-v` to be rejected (fail-closed) while `--verbose` works.
  - Checked `gpg_commands[]` (`:236-254`): all 17 command options are properly classified into `userid_args` (`true` vs `false`), preventing mixing file-taking and userid-taking commands. `--ignore-time-conflict` is restricted to `--verify` alone (`gpg-common.c:450`).
  - Checked `src/gpg-list-options.c:239`: exact `"help"` bypass passes only the literal `"help"` to `--list-options`/`--verify-options`/`--export-options`, which causes GnuPG to print option help and exit.
- **Found:** Clean for option-parser confusion / command injection (the remaining option-filter defects are over-permissive allow-list entries for `--trusted-key` and `--trust-model`, tracked under (c) and (f)).

## (f) Policy, authorization & state machine
- **Checked:**
  - `src/gpg-common.h:108-226`: audited every entry in `gpg_allowed_options[]` for cross-client persistent state mutation or trust-boundary violation in the VaultVM (`guest -> VaultVM` over `qubes.Gpg`).
  - **`opt_trusted_key` (`src/gpg-common.h:209`, `:361`):** allows a frontend qube to pass `--trusted-key <keyid>`, which causes GnuPG in the VaultVM to mark an existing public key in the vault keyring as `TRUST_ULTIMATE` persistently in `~/.gnupg/trustdb.gpg` across reboots and across all client qubes.
  - **`opt_trust_model` (`src/gpg-common.h:208`, `:360`):** allows a frontend qube to pass `--trust-model <model>` with any value (no value validation in `gpg-common.c`), allowing `--trust-model tofu`/`tofu+pgp` to create `~/.gnupg/tofu.db` and `--trust-model classic`/`pgp`/`tofu` to persistently rewrite the trust model stored in VaultVM's `trustdb.gpg` for subsequent requests from all clients.
  - Checked all other allowed options (`--export-ownertrust`, `--show-session-key`, `--list-config`, `--with-secret`, `--with-keygrip`, `--always-trust`, `--try-all-secrets`, `--try-secret-key`, `--unwrap`, `--skip-verify`, `--sender`, `--set-filename`, `--sig-notation`, `--cert-notation`, `-N`, `--s2k-*`): none leak private keys, bypass vault isolation, or persistently mutate VaultVM trust/keyring state.
  - Checked `src/gpg-list-options.c:168-235`: `allowed` vs `allowed_negated` and `has_argument` flags in `struct listopt` (`gpg-common.h:377-380`) are enforced strictly; negated options cannot take arguments (`:222`).
- **Found:** 2 leads in `src/gpg-common.h:208-209` (`Q44-G-0166-01` and `Q44-G-0166-02`).

## (g) Network & firewall
- **Checked:**
  - `src/gpg-common.h` and `src/gpg-list-options.c` contain no network, firewall, nftables, routing, or socket logic.
  - Verified that `--trusted-key`'s optional LDAP keyserver fetch mentioned in `man gpg` is blocked both by VaultVM being offline by default and by `gpg-server.c:81` forcing `--disable-dirmngr` (and keyserver options are absent from `gpg_allowed_options[]`).
- **Found:** Clean (not applicable).

## (h) Error paths & resource exhaustion
- **Checked:**
  - `src/gpg-list-options.c:1-256`:
    - No heap allocations, no file descriptors opened, no locks acquired.
    - Every error path terminates the per-request `gpg-server` process immediately via `errx(1, ...)` or `abort()`.
    - Verified termination / loop progress measure for every loop: `buf_consume_delims` (`:75`), `consume_subpackets_argument` (`:121`, each iteration advances `untrusted_cursor` by >=1 byte via `consume_subpacket_number` or exits), `read_option` (`:137`), `find_option` (`:158`), `fixup_option_list` (`:173`, each iteration advances `untrusted_cursor` by `option_len >= 1` via `buf_put` or exits), `sanitize_option_list` (`:241`). Total work is strictly linear `O(len)` with `len < COMMAND_MAX_LEN` (1024) on the server (`strchr` at `:117` runs at most once per quoted argument, bounded by `O(len^2)` <= ~10^6 byte scans worst case, negligible).
  - `src/gpg-common.h`: checked `--s2k-count` (GnuPG caps at `65011712`), `--max-output` (protective cap), `MAX_FDS` (`16`), `MAX_FD_VALUE` (`1024`). None enable cross-qube persistent DoS.
- **Found:** Clean.

## (i) Historical QSB & duplicate check
- **Checked `/srv/lanes/qubeswave/history.tsv`, `/srv/lanes/qubeswave/ref/qubes-secpack/QSBs/`, and `/srv/lanes/qubeswave/ref/tracker/`:**
  - **QSB-071 (2021-09-09):** Fatal options filtering flaw (`--s2k-*`, `--export-ssh-key`, `--with-colons`, `--default-recipient`, `--display` arity/alias bugs). Verified all QSB-071 fixes remain intact in `r44` `src/gpg-common.h` and no sibling arity/prefix mismatches remain against GnuPG 2.4.4.
  - **QSB-084 (2022-08-06):** `--command-fd` file-existence leak and repeated `--*-fd` FD confusion. Verified `opt_command_fd` remains excluded from `gpg_allowed_options[]` (`src/gpg-common.h:108-226`) and single-use FD checks remain in `src/gpg-common.c:408-420`.
  - **QSB-124 (2026):** `split-gpg2` Assuan line-filtering bypass (different repo/codebase).
  - **Prior audit / tracker records:**
    - `ADV:07-LOW-split-gpg-vault-crash-and-trust-poisoning` (`ref/tracker/advisories/02-outside-threat-model-worth-fixing/07-LOW-split-gpg-vault-crash-and-trust-poisoning.md`), `QubesOS/qubes-issues#11398` (open, `[sec:low]`), and `QubesOS/qubes-app-linux-split-gpg#125` (open PR, `Disallow --trusted-key`) already cover `LEAD Q44-G-0166-01` (`--trusted-key`). Still unpatched in `r44` (`qubes-app-linux-split-gpg` v2.0.89).
    - `ADV:07` and `ref/tracker/work/SPLIT-GPG-11398-PR/notes/trust-model-note.md` already document `LEAD Q44-G-0166-02` (`--trust-model` writing `trustdb.gpg` / `tofu.db`), which was intentionally deferred from PR `#125` and remains unsubmitted upstream and unpatched in `r44`.
- **Found:** Both leads in `src/gpg-common.h` are already tracked in `history.tsv` / `ref/tracker/` and remain unpatched in `r44`; no new unfixed sibling variants were found in `src/gpg-common.h` or `src/gpg-list-options.c`.
