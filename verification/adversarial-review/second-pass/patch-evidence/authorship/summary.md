# Authorship correction of nine fix/security-hardening branches (2026-11-30)

Every commit in `origin/main..fix/security-hardening` of the nine repos below is now authored and committed by `faycalbaklouti <faycalbaklouti@users.noreply.github.com>`, which is also each repo's local `user.name` / `user.email`. Messages, author dates, committer dates and trees are byte-identical to the old commits (each new object was compared with the expected bytes from `git cat-file commit`), except for the two intended edits shown below. Every commit keeps its single `Co-authored-by: sisyphus-dev-ai` trailer. No code changed.

| Repo | Old tip | New tip | Commits | Trees identical (or intended diff) | git am |
|---|---|---|---|---|---|
| qubes-core-admin-linux | `cd81066ceb75` | `dc6b7cb27e5e` | 2 (2 rewritten) | identical: `e073cf35dec7` = `e073cf35dec7` (2/2 commit trees identical) | exit 0, 2/2 applied on a fresh origin/main worktree, result tree = new tip tree |
| qubes-manager | `17cf778a0353` | `673683dca4dd` | 2 (2 rewritten) | identical: `17d1da982dca` = `17d1da982dca` (2/2 commit trees identical) | exit 0, 2/2 applied on a fresh origin/main worktree, result tree = new tip tree |
| qubes-mgmt-salt | `adf89500eddb` | `d63628bf46b5` | 1 (1 rewritten) | identical: `233097fcd736` = `233097fcd736` (1/1 commit trees identical) | exit 0, 1/1 applied on a fresh origin/main worktree, result tree = new tip tree |
| qubes-repo-templates | `1a51cd001f5f` | `778f253dfd16` | 1 (1 rewritten) | identical: `240262c4ebc4` = `240262c4ebc4` (1/1 commit trees identical) | exit 0, 1/1 applied on a fresh origin/main worktree, result tree = new tip tree |
| qubes-vmm-xen-stubdom-linux | `058950fd9050` | `ce3fac31bf4c` | 3 (2 rewritten, 1 already correct and kept) | intended diff only: tree `7114b798dc03` -> `9f8a091dd592`, 1 changed line (`qemu/gui-agent-qubes-gui.patch` From: header, see below) | exit 0, 3/3 applied on a fresh origin/main worktree, result tree = new tip tree |
| qubes-app-linux-split-gpg | `1c1abb1622c9` | `0e0815132b97` | 1 (1 rewritten) | identical: `eeca913833f3` = `eeca913833f3`; commit message corrected (see below) | exit 0, 1/1 applied on a fresh origin/main worktree, result tree = new tip tree |
| qubes-anaconda-addon | `5214c9d04407` | `229a5f0baba2` | 1 (1 rewritten) | identical: `c1f7412c65f8` = `c1f7412c65f8` (1/1 commit trees identical) | exit 0, 1/1 applied on a fresh origin/main worktree, result tree = new tip tree |
| qubes-desktop-linux-manager | `42b856220a63` | `d9622e75da8b` | 1 (1 rewritten) | identical: `e7eac0919787` = `e7eac0919787` (1/1 commit trees identical) | exit 0, 1/1 applied on a fresh origin/main worktree, result tree = new tip tree |
| qubes-core-admin | `2c6e67182664` | `2a68bab0d3d6` | 4 (4 rewritten) | identical: `d705093e5d30` = `d705093e5d30` (4/4 commit trees identical) | exit 0, 4/4 applied on a fresh origin/main worktree, result tree = new tip tree |

## Commit mapping

| Repo | Old commit | New commit | Tree | Message | Author date | Committer date |
|---|---|---|---|---|---|---|
| qubes-core-admin-linux | `723e6423769b` | `93f2eedf0fff` | identical | identical | 2026-11-29T23:17:27+00:00 (kept) | 2026-11-29T23:36:39+00:00 (kept) |
| qubes-core-admin-linux | `cd81066ceb75` | `dc6b7cb27e5e` | identical | identical | 2026-11-30T01:58:03+00:00 (kept) | 2026-11-30T01:58:03+00:00 (kept) |
| qubes-manager | `f9149d4ea604` | `21a89ed9c510` | identical | identical | 2026-11-30T14:33:51+00:00 (kept) | 2026-11-30T14:33:51+00:00 (kept) |
| qubes-manager | `17cf778a0353` | `673683dca4dd` | identical | identical | 2026-11-30T15:33:14+00:00 (kept) | 2026-11-30T15:33:14+00:00 (kept) |
| qubes-mgmt-salt | `adf89500eddb` | `d63628bf46b5` | identical | identical | 2026-11-30T14:40:12+00:00 (kept) | 2026-11-30T15:33:15+00:00 (kept) |
| qubes-repo-templates | `1a51cd001f5f` | `778f253dfd16` | identical | identical | 2026-11-30T14:40:12+00:00 (kept) | 2026-11-30T14:40:12+00:00 (kept) |
| qubes-vmm-xen-stubdom-linux | `800343e40941` | `800343e40941` (unchanged) | identical | identical | 2026-11-29T22:54:45+00:00 (kept) | 2026-11-29T23:53:14+00:00 (kept) |
| qubes-vmm-xen-stubdom-linux | `bd86bd6a9786` | `0a35aecfc7a5` | 1 line in `qemu/gui-agent-qubes-gui.patch` | identical | 2026-11-30T14:33:51+00:00 (kept) | 2026-11-30T14:33:51+00:00 (kept) |
| qubes-vmm-xen-stubdom-linux | `058950fd9050` | `ce3fac31bf4c` | 1 line in `qemu/gui-agent-qubes-gui.patch` | identical | 2026-11-30T15:33:16+00:00 (kept) | 2026-11-30T15:33:16+00:00 (kept) |
| qubes-app-linux-split-gpg | `1c1abb1622c9` | `0e0815132b97` | identical | corrected | 2026-11-29T22:13:44+00:00 (kept) | 2026-11-29T23:54:15+00:00 (kept) |
| qubes-anaconda-addon | `5214c9d04407` | `229a5f0baba2` | identical | identical | 2026-11-30T14:36:13+00:00 (kept) | 2026-11-30T18:45:55+00:00 (kept) |
| qubes-desktop-linux-manager | `42b856220a63` | `d9622e75da8b` | identical | identical | 2026-11-30T19:11:04+00:00 (kept) | 2026-11-30T19:12:21+00:00 (kept) |
| qubes-core-admin | `edf402d833b2` | `1dd5be1dde57` | identical | identical | 2026-11-29T23:17:27+00:00 (kept) | 2026-11-30T19:22:31+00:00 (kept) |
| qubes-core-admin | `07eea1575335` | `db6711cbd3d0` | identical | identical | 2026-11-30T18:50:31+00:00 (kept) | 2026-11-30T19:22:31+00:00 (kept) |
| qubes-core-admin | `3c566415a096` | `10f2d451c15f` | identical | identical | 2026-11-30T18:50:31+00:00 (kept) | 2026-11-30T19:22:31+00:00 (kept) |
| qubes-core-admin | `2c6e67182664` | `2a68bab0d3d6` | identical | identical | 2026-11-30T18:50:31+00:00 (kept) | 2026-11-30T19:22:31+00:00 (kept) |

## Intended edit 1: qubes-vmm-xen-stubdom-linux, `qemu/gui-agent-qubes-gui.patch` header

Amended in the commit that adds the file (`bd86bd6a9786` -> `0a35aecfc7a5`); the later commit carries the same file. `git diff 058950fd9050 ce3fac31bf4c` is the whole difference between the old and new branch (`--numstat`: `1	1	qemu/gui-agent-qubes-gui.patch`):

```diff
diff --git a/qemu/gui-agent-qubes-gui.patch b/qemu/gui-agent-qubes-gui.patch
index 0690e77..453f21f 100644
--- a/qemu/gui-agent-qubes-gui.patch
+++ b/qemu/gui-agent-qubes-gui.patch
@@ -1,4 +1,4 @@
-From: Qubes OS Security Audit <security@qubes-os.org>
+From: faycalbaklouti <faycalbaklouti@users.noreply.github.com>
 Subject: [PATCH] qubes-gui: free surface->xen_refs on destroy/error and reconnect to qubesgui_domid
 
 ---
```

## Intended edit 2: qubes-app-linux-split-gpg, commit message only

The code accepts only always, direct and auto (`allowed_trust_models` in `src/gpg-common.c`; `src/test-trust-options.sh` expects classic and pgp to be refused), but the old message listed pgp and classic as still allowed. The tree is unchanged; only this paragraph of the message changed:

```diff
--- a/1c1abb1622c9 message
+++ b/0e0815132b97 message
@@ -10,8 +10,10 @@
 options: --trusted-key is stored by GnuPG in the backend trustdb.gpg,
 so one client could raise the validity of any key for every other
 client.  Drop it from the allowed options (and from the client
-wrapper), and restrict --trust-model to always, pgp, classic, direct
-and auto so that tofu models cannot create tofu.db in the backend.
+wrapper), and restrict --trust-model to always, direct and auto so
+that tofu and tofu+pgp cannot create tofu.db in the backend and pgp
+and classic cannot permanently change the trust model stored in the
+backend trustdb.gpg.
 
 Add "make -C src check": a sanitizer-built multiplexer test that splits
 each header at k=1..7 over a SOCK_SEQPACKET socketpair, and a
```

## qubes-vmm-xen-stubdom-linux harness re-run

Run in the main checkout at the new tip `ce3fac31bf4c`, whose tree equals the `git am` result (`9f8a091dd592`); the checkout has the `qemu/gui-agent` submodule the wiring test needs.

- `python3 -m pytest -v -p no:cacheprovider tests/test_stubdom_tcb_fixes.py`: exit 0, 2 passed (`test_actual_patched_xen_pt_pci_write_config_under_asan_ubsan`, `test_gui_agent_patch_wiring_and_dry_run_apply`)
- `make -C tests check`: exit 0, 18 PASS / 0 FAIL (ASan/UBSan vchan-socket-proxy harness, `sh -n ../rootfs/init`, dm-argv init test under busybox sh and bash); the `invalid file descriptor ...` and `empty socket path` lines in the log are the proxy's own messages for the arguments the negative cases expect it to reject
- `make -C tests clean`: exit 0 (removed `tests/test-vchan-socket-proxy`; `git status --porcelain` is empty afterwards)
- Full log: `/srv/qubes-lab/runs/2026-11-30-hostile2/improve/authorship/logs/qubes-vmm-xen-stubdom-linux.harness.log`

## Exported patches

| Patch | Lines matching security@qubes-os.org or ubuntu@ip- | git am log |
|---|---|---|
| `/srv/qubes-lab/runs/2026-11-30-hostile2/improve/authorship/qubes-core-admin-linux.patch` | 0 | `/srv/qubes-lab/runs/2026-11-30-hostile2/improve/authorship/logs/qubes-core-admin-linux.am.log` |
| `/srv/qubes-lab/runs/2026-11-30-hostile2/improve/authorship/qubes-manager.patch` | 0 | `/srv/qubes-lab/runs/2026-11-30-hostile2/improve/authorship/logs/qubes-manager.am.log` |
| `/srv/qubes-lab/runs/2026-11-30-hostile2/improve/authorship/qubes-mgmt-salt.patch` | 0 | `/srv/qubes-lab/runs/2026-11-30-hostile2/improve/authorship/logs/qubes-mgmt-salt.am.log` |
| `/srv/qubes-lab/runs/2026-11-30-hostile2/improve/authorship/qubes-repo-templates.patch` | 0 | `/srv/qubes-lab/runs/2026-11-30-hostile2/improve/authorship/logs/qubes-repo-templates.am.log` |
| `/srv/qubes-lab/runs/2026-11-30-hostile2/improve/authorship/qubes-vmm-xen-stubdom-linux.patch` | 0 | `/srv/qubes-lab/runs/2026-11-30-hostile2/improve/authorship/logs/qubes-vmm-xen-stubdom-linux.am.log` |
| `/srv/qubes-lab/runs/2026-11-30-hostile2/improve/authorship/qubes-app-linux-split-gpg.patch` | 0 | `/srv/qubes-lab/runs/2026-11-30-hostile2/improve/authorship/logs/qubes-app-linux-split-gpg.am.log` |
| `/srv/qubes-lab/runs/2026-11-30-hostile2/improve/authorship/qubes-anaconda-addon.patch` | 0 | `/srv/qubes-lab/runs/2026-11-30-hostile2/improve/authorship/logs/qubes-anaconda-addon.am.log` |
| `/srv/qubes-lab/runs/2026-11-30-hostile2/improve/authorship/qubes-desktop-linux-manager.patch` | 0 | `/srv/qubes-lab/runs/2026-11-30-hostile2/improve/authorship/logs/qubes-desktop-linux-manager.am.log` |
| `/srv/qubes-lab/runs/2026-11-30-hostile2/improve/authorship/qubes-core-admin.patch` | 0 | `/srv/qubes-lab/runs/2026-11-30-hostile2/improve/authorship/logs/qubes-core-admin.am.log` |

Old tips are recorded in `logs/old-tips.json`; to undo a repo: `git -C <repo> reset --keep <old tip>`.

IMPROVE_COMPLETE
