# Top Qubes community projects: verified patches (C1)

This folder has 8 patch files for the most used Qubes community projects. They cover `wyng-backup` and `wyng-util-qubes` on Codeberg, with their `main` branches and the development branches `09alpha` and `10alpha`, `maqp/tfc`, the `freedomofpress/securedrop-*` projects and `Qubes-Community/Contents`. All 8 are third-party patches below the Qubes security bulletin threshold, described in [`55-HIGH-COMMUNITY`](../../../../advisories/02-outside-threat-model-worth-fixing/55-HIGH-COMMUNITY-wyng-backup-plaintext-downgrade-wyng-util-qubes-securedrop-and-tfc.md) in `02-outside-threat-model-worth-fixing`, with 0 QSBs.

All 8 apply cleanly with `git am --whitespace=error` onto their upstream commits of 9 December 2026 in [`community-repos-2026-12-09-34repos.json`](../../../../verification/maintainer-triage/community-repos-2026-12-09-34repos.json). That includes the active pre-release branches on Codeberg, `wyng-backup` `origin/09alpha` `f2cf5bd566` and `wyng-util-qubes` `origin/10alpha` `65a1b5f25b`.

Each patch has a deterministic test that fails before the fix and passes after. The tests used Btrfs pools in private namespaces with the real command-line tools, 100% of the upstream test suites of `securedrop-workstation` (`257` passed) and `securedrop-client` (`21/21` `log`, `110` `export`, `6/6` Rust `proxy`, `30/30` Python `proxy`), and Qubes 4.3 `nftables` captures across 4 namespaces. Three archived and deprecated projects, `securedrop-{export,log,proxy}`, tested `CLEAN` in [`c1-top-community-coverage.md`](../../../../verification/verified-patches/expansion/coverage-ledgers/c1-top-community-coverage.md).

<details>
<summary>Review records</summary>

Both reviewers passed every patch in round 3: [`anthropic/claude-fable-5-2`](../../../../verification/verified-patches/expansion/reviews/fable-5-2-c1-top-community-review.md) and [`google/gemini-4-carbon`](../../../../verification/verified-patches/expansion/reviews/gemini-4-carbon-c1-top-community-review.md).

</details>

## The patches

### tasket/wyng-backup

Patch [`tasket__wyng-backup.patch`](tasket__wyng-backup.patch) for `codeberg.org/tasket/wyng-backup` `main` (`v0.8.1`, `0af2e76aad`, 268 stars on GitHub and 9 on Codeberg).

HIGH for Wyng encrypted-backup users: Blocks practical UUID-swap and same-UUID plaintext (`ci = 00`) remote archive downgrades (`rc=0 -> rc=3` across `list`/`verify`/`receive`/`arch-check`/`send`, preventing forged restores and unencrypted next backups; see [WORKAROUNDS.md §22](../../../../advisories/WORKAROUNDS.md#22-third-party-wyng-encrypted-backups-wyng-backup--wyng-util-qubes-plaintext-archive-swap-self-check)) while supporting rotating encrypted drives, deliberate `arch-init` / `--change-uuid`, fresh-machine DR, and truncated-cache self-repair; also blocks pre-validation `volinfo` path traversal.

### tasket/wyng-backup-09alpha

Patch [`tasket__wyng-backup-09alpha.patch`](tasket__wyng-backup-09alpha.patch) for `codeberg.org/tasket/wyng-backup` `09alpha` (`f2cf5bd566`, `2026-12-08`).

Ports the full UUID-swap & same-UUID downgrade and `volinfo` traversal fixes to Codeberg's active `09alpha` branch (fixing `get_configs_remote()` `except Exception:` cache wipe and `_save_overview()` leading-`/` `os.path.join` cache-index wipe), plus `_arch_sync()` chunk digest/AEAD verification & counter sync, V4 `archive.salt` KDF bounds under `python3 -O`, and `_arch_check --clean` VID quoting.

### tasket/wyng-util-qubes

Patch [`tasket__wyng-util-qubes.patch`](tasket__wyng-util-qubes.patch) for `codeberg.org/tasket/wyng-util-qubes` `main` (`09beta`, `885d3e82a2`, runs in `dom0`).

Rejects symlinks/FIFOs/traversal in `qmeta.tgz` and `_do_restore()` (`notes.txt`/`firewall.xml` symlink leak when paired with an unencrypted/downgraded archive), inserts `--passcmd=/usr/bin/printenv WYNGPASS` at argv index 1 ahead of `--` for Python API callers (`verify`/`prune`/`delete`), scopes `expat` `DOCTYPE`/`ENTITY` validation strictly to active `qubes.xml` (so truncated historical `/var/lib/qubes/backup/qubes-*.xml` files never lock out backups), scopes bad `firewall.xml` to that single qube, and retains `backup-restore-in-progress` on failed VM settings restores.

### tasket/wyng-util-qubes-10alpha

Patch [`tasket__wyng-util-qubes-10alpha.patch`](tasket__wyng-util-qubes-10alpha.patch) for `codeberg.org/tasket/wyng-util-qubes` `10alpha` (`65a1b5f25b`, `2026-12-06`).

Ports `qmeta.tgz` safe tar extraction, `_do_restore()` symlink rejection, scoped active-`qubes.xml` `DOCTYPE`/`ENTITY` check, per-qube `firewall.xml` error scoping, `backup-restore-in-progress` retention, dotted Qubes 4.3 VM validation, and `--check-after-send` passphrase/argument propagation to Codeberg's active `10alpha` branch.

### Qubes-Community/Contents

Patch [`Qubes-Community__Contents.patch`](Qubes-Community__Contents.patch) for `github.com/Qubes-Community/Contents` `master` (`bb88fb9597`, 261 stars).

Upgrades the ExpressVPN ProxyVM guide to Qubes 4.2/4.3 `nftables` (blocking IPv4 leaks when `iptables` is absent and IPv6 leaks when IPv6 is enabled; `0` cleartext packets across `v6on` & `v6off`), fixes unreversed redirection in `qvm-copy-to-vm2.sh`, fixes `mount_lvm_image.sh` named-DispVM `qvm-start`/attach/detach/`qvm-shutdown`/`qvm-remove` lifecycle, and hardens `qvm-copy-to-dom0.sh` / `build-archlinux.sh`.

### freedomofpress/securedrop-client

Patch [`freedomofpress__securedrop-client.patch`](freedomofpress__securedrop-client.patch) for `github.com/freedomofpress/securedrop-client` `main` (`72630be6f5`, 59 stars).

Hardens `securedrop.Proxy` (case-insensitive `X-Request-ID`, pre-log HTTP method check, 10 MB JSON cap, `qdb_read()` null-handle & `free()`), `securedrop-export` (`safe_extractall` PEP 706 `filter="data"` with Python 3.11 fallback & `0o700` empty/leaf dirs), and `sd-log` (`21/21` `log`, `110` `export`, `6/6` Rust `proxy`, `30/30` Python `proxy` upstream suites PASS).

### maqp/tfc

Patch [`maqp__tfc.patch`](maqp__tfc.patch) for `github.com/maqp/tfc` `master` (`ab76f2d8a8`, 1,328 stars).

Caps pre-validation sequence-gap allocations while resynchronizing after real `>5,000`-packet link outages (`4/4` valid packets delivered; `2^40` pre-MAC `MemoryError` & malformed-frame 1-packet lockout fixed; `no security impact demonstrated`), bounds `qubes/writer.py` frame sizes & queue depth with atomic staging, confines `load_cached_file()` base26 IDs, and refreshes all `254/254` BLAKE2b digests in `install/pinned_hashes.txt` + `install.sh`.

### freedomofpress/securedrop-workstation

Patch [`freedomofpress__securedrop-workstation.patch`](freedomofpress__securedrop-workstation.patch) for `github.com/freedomofpress/securedrop-workstation` `main` (`0b340c0141`, 189 stars).

`dom0`-local file-mode hygiene (`0600` direct writes in `tails_import.py`, omitting `sd-journalist.sec` from dev `/srv/salt`), USB space-label fix & path normalization in `securedrop-submission-key.py`, and `--with-colons` primary secret-key fingerprint check (`257` upstream local tests PASS; `no security impact demonstrated`).

Opened by this audit: [freedomofpress/securedrop-workstation#2071](https://github.com/freedomofpress/securedrop-workstation/pull/2071) (pull request, merged on 21 December 2026), [freedomofpress/securedrop-workstation#2070](https://github.com/freedomofpress/securedrop-workstation/issues/2070) (issue, closed as completed the same day).

Models used: text of this page rewritten by Claude Opus 5.5 from the earlier version. Review by GPT 6.3 Astra.

Written with AI assistance.
