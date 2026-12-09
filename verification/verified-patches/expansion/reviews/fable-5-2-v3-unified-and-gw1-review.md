# Independent review of the five unified patches from `verify-and-build-carbon-v3`

- **Reviewer:** `anthropic/claude-fable-5-2` (opposite model family to the builder, `gemini-4-carbon`)
- **Date:** 2026-12-09
- **Reviewed (read-only):** `/srv/qubes-lab/runs/expansion-20261209/verify-and-build-carbon-v3/` (`SUMMARY.md`, `review.md`, `patches/`, `tests/`, `logs/`)
- **My workspace:** `/srv/qubes-lab/runs/expansion-20261209/verify-fable-v3-unified/`
- **Not touched:** `/srv/qubes-lab/repos/`, `/srv/qubes-lab/tracker/`, dom0, the Carbon workspace. Every clone was made with `git clone --no-hardlinks` (0 hard-linked files in `clones/`).

## Verdicts, most important first

| # | Patch (`sha256` prefix) | Verdict | The one thing that matters |
|---|---|---|---|
| 2 | `qubes-builderv2.patch` (`22bd7b60…`) | **NEEDS-CHANGE** | The patch says a compromised fetch executor "cannot trigger command execution on the builder host". With the patch applied, two tree layouts still make host-side git run a command taken from the tree. About a dozen added lines close both. |
| 3 | `qubes-builderv2-github.patch` (`5000579e…`) | **NEEDS-CHANGE** | Same gap in `notify_issues.py` (one of the two layouts). Four added lines close it. The `Upload-component` fix itself is correct. |
| 1 | `qubes-mirage-firewall.patch` (`59c14957…`) | **NEEDS-CHANGE** | The new "pre-seeded NAT" guard also drops legitimate replies in the README's "OpenBSD-like netvm" setup. A change to one `match` arm keeps the guard and restores that setup. The reproducible-build hash in the patch is correct for the patch as submitted and has to be updated with the change. |
| 4 | `qubes-app-split-git.patch` (`10fa4344…`) | **NEEDS-CHANGE** | Security behaviour is right (forged tags, revoked and expired keys are refused). Two things that work upstream stop working: repositories whose name contains `+` and `@dispvm:NAME` / `uuid:` targets, and `list_head_only=0` on any repository that has one tag the client cannot verify. |
| 5 | `qubes-gui-agent-windows-gw1.patch` (`cb5a2fd5…`) | **PASS** | Fix is correct and minimal. Two wording notes only. |

"NEEDS-CHANGE" here never means "the finding is wrong". All claimed bugs reproduce. It means the patch as written either leaves part of what it promises open (2, 3) or breaks something that works today (1, 4). Each section ends with the exact diff, and each diff was applied and re-tested.

Reviewer fixups (apply with `git apply` on top of the patch under review; each one reproduces exactly the tree I tested):

```
fixups/qubes-builderv2.review-fixup.diff          sha256 02dae473fd11045bad89a9167961e0e63d518e56bb2445e62997584234b844c4
fixups/qubes-builderv2-github.review-fixup.diff   sha256 308374c452adc76a339ef0841318862e6a7161e825aa7c9f316e00aceb741625
fixups/qubes-mirage-firewall.review-fixup.diff    sha256 ab285280e19b242f70cb1228f1a22c04686ffaffb14e10b236b4987ba721f5d1
fixups/qubes-app-split-git.review-fixup.diff      sha256 423128504b1d5c4b88eb46325c7a9333fb9f508baca15cf3ec732642284444d6
```

## What kind of evidence this review contains

Nothing in this review is a live Qubes OS run. I did not drive dom0 and I make no claim about the live lab or its package state. The tiers used below are:

| Tier | Meaning | Used for |
|---|---|---|
| Build | The upstream build recipe, unmodified, in the upstream-pinned container | mirage unikernel hash |
| Source-bound end-to-end | The real programs of the tree with real git / gpg / gpgv; only the transport (qrexec, Xen network rings, QubesDB) is a stand-in | mirage pipeline, split-git, builder host-git |
| Source-bound sanitizer | Functions cut out of the real C file, compiled on Linux with ASan and UBSan | GW-1 |
| Upstream suite | The project's own pytest files and linters, same selection on the unpatched and the patched tree | both builder repositories |
| Reading | Conclusions from reading code; marked as such | everything labelled "by reading" |

## Checks common to all five patches

| Check | Result |
|---|---|
| File hashes equal the ones in the task and in Carbon's `SHA256SUMS.txt` | yes, all five (`logs/patch-sha256.txt`) |
| Patch base equals upstream's default branch today (`git ls-remote` against the five upstream repositories) | yes: mirage `1c582c82f6`, builderv2 `12fc331b83`, builderv2-github `4d5630ed3c`, split-git `12fd1451d5`, gui-agent-windows `e32cf3a072` (`v4.2.3`) |
| `git am --whitespace=error` on a fresh `--no-hardlinks` clone of `origin/HEAD` | exit 0 for all five; one commit each; clean tree; `git diff --check` clean (`logs/git-am.log`) |
| GW-1 stacked after `s7-windows-tools-pvdrivers/qubes-gui-agent-windows.patch` | exit 0; also in the reverse order; both orders give the same tree `3b5fb5df58…` (`logs/git-am-gw1-stacked.log`) |
| `Author:` | `faycalbaklouti <faycalbaklouti@users.noreply.github.com>` in all five |
| `Co-authored-by:` | `sisyphus-dev-ai <sisyphus-dev-ai@users.noreply.github.com>` in all five |
| Folder placement | `02-outside-threat-model-worth-fixing` is right for all five; reasons are given per patch. None of them is a QSB candidate. |

---

## 2. `qubes-builderv2.patch` — NEEDS-CHANGE

**What the patch is for, in one sentence:** after the fetch stage copies a source tree (with its `.git/`) out of the disposable fetch executor, the builder host runs `git` in that tree, and git will run commands named in the tree's own git configuration.

### What I confirmed

| Item | Result | Where |
|---|---|---|
| The bug is real on upstream `12fc331b83` | yes: 4 of 4 hostile trees run a command on the host | `logs/builderv2-bv1-matrix-*.log`, rows `tree=base` |
| The patch stops the two layouts Carbon tested (hostile keys inside `.git/config`) | yes | same logs, rows K1 and K2 |
| Carbon's regression tests on the patched tree | 16 passed | `logs/builderv2-checks.log` |
| Carbon's regression tests on the unpatched tree | cannot be collected (they import the new helper), so they are not a before/after pair by themselves; the matrix below is | same log |
| A tree produced by upstream's own `get-and-verify-source.py` (full and shallow clone, with a submodule, then the "already fetched, updating" run) passes the new validation | yes | `tests/builder/test_fable_bv1_extra.py`, section 2 |
| Upstream pytest, 11 files, Fedora 42 container with network | unpatched: 316 passed, 12 failed, 6 skipped. Patched: the same numbers and the same 12 test ids. The 12 need a Docker or Qubes executor (11) or fail the same way without the patch (1). No test of `tests/test_scripts.py`, the file that exercises the changed `get-and-verify-source.py` against real repositories, fails in either tree. | `logs/builderv2-checks.log` |
| `black` (project setting: line length 80) | every file the patch touches is clean. `black --check .` still reports 3 files, all in `tests/`, all untouched by the patch and reported for the unpatched tree too. | same log |
| `mypy` (project `mypy.ini`) | 5 errors, all in `qubesbuilder/executors/container.py`, identical with and without the patch (they come from the Docker/Podman type stubs in my container). No error in a touched file. | same log |
| `shellcheck` on the 10 shell scripts the patch touches | 0 findings; `bash -n` clean | same log |

I could not reproduce Carbon's exact figure "211/211": I ran more upstream test files than they did. The comparison that matters holds: nothing that passes without the patch fails with it.

### The problem: two tree layouts still run a command on the host

The patch validates `<source>/.git/config` (and `.git/modules/**/config`) and then starts `git -C <source> …`. Git does not have to use `<source>/.git`:

- **K3 — empty `.git` directory.** If `<source>/.git` exists but is not a usable repository, git falls back to treating `<source>` itself as a bare repository and reads `<source>/config`. The validator looked at `<source>/.git/config`, which does not exist, and found nothing to object to.
- **K4 — nested repository.** `git status` and `git diff` (used by `qb package diff`) start another `git` inside every nested repository recorded in the index. That nested repository has its own git directory (`sub/.git/`, or wherever `sub/.git` points) and its own config, which nothing validated.

Both give the attacker a free-form git config again; a `filter.<name>.clean` entry is then run by `git status`.

`tests/builder/bv1_matrix.py` uses only entry points that also exist in the unpatched tree, so one script gives the before and after. "YES" means a marker file was created on the host by a command that came from the tree:

| Hostile tree | Host entry point | upstream | patch | patch + fixup |
|---|---|---|---|---|
| K0 control: honest tree with an uncommitted change | `qb package diff` | no | no | no |
| K1 `.git/config`: promisor remote, missing `HEAD` object | `get_source_commit_hash()` | **YES** | no | no |
| K2 `.git/config`: `core.fsmonitor` | `qb package diff` | **YES** | no | no |
| K3 empty `.git` directory, repository files in the source directory itself | `qb package diff` | **YES** | **YES** | no |
| K4 honest `.git/config`, nested repository with its own config | `qb package diff` | **YES** | **YES** | no |

Identical on git 2.43.0 (the lab host) and git 2.54.0 (Fedora 42 container). A further K3-style tree (`log.showSignature` plus `gpg.program`) makes `run_host_git(["log", …])` run a program from the tree; `qubes-builderv2` itself never calls `log`, the companion repository does (section 3).

What this does **not** show: with K3 I did not get `get_source_commit_hash()` or `get_version()` to run a command on either git version, so I do not claim the automatic `qb package fetch` path is still open. The demonstrated open path is `qb package diff`, which a person runs by hand.

### Exact minimal change

```diff
--- a/qubesbuilder/cli/cli_package.py
+++ b/qubesbuilder/cli/cli_package.py
@@ -257,7 +257,9 @@ def diff(obj: ContextObj):
         try:
             status = run_host_git(
                 component.source_dir,
-                ["status", "--porcelain"],
+                # do not run git inside nested repositories of the tree:
+                # their git dirs are not covered by the config validation
+                ["status", "--porcelain", "--ignore-submodules=all"],
                 check=True,
             )
             if status.stdout.strip():
@@ -265,6 +267,7 @@ def diff(obj: ContextObj):
                     component.source_dir,
                     [
                         "diff",
+                        "--ignore-submodules=all",
                         "--no-ext-diff",
                         "--no-textconv",
                         "--color=always",
--- a/qubesbuilder/common.py
+++ b/qubesbuilder/common.py
@@ -415,9 +415,16 @@ def run_host_git(
             "GIT_CEILING_DIRECTORIES": str(resolved_dir.parent),
         }
     )
+    # Name the git dir and work tree explicitly: with discovery, a tree whose
+    # ".git" is not a usable repository makes git treat the source directory
+    # itself as a bare repository and read its (unvalidated) "config".
     cmd = [
         "git",
         "--no-pager",
+        "--git-dir",
+        str(resolved_dir / ".git"),
+        "--work-tree",
+        str(resolved_dir),
         "-c",
         "core.fsmonitor=false",
         "-c",
```

Why the option has to be on the command line (by reading git's `submodule.c` and `diff-lib.c`, not tested): a `-c diff.ignoreSubmodules=all` default can be overridden per submodule by `submodule.<name>.ignore`, which is on the patch's own allow-list and can also come from the tree's `.gitmodules`; `--ignore-submodules=all` cannot.

Re-test with the fixup: matrix 0 of 4, Carbon's 16 tests pass, upstream pytest unchanged (316 / 12 / 6, same ids), `black` and `mypy` results unchanged (`logs/builderv2-checks.log`, sections `[fix]`). Cost of the fixup: `qb package diff` no longer reports changes inside submodules.

### Notes that do not block

- **Developer trees.** The allow-list rejects harmless local settings such as `push.default`, `remote.pushDefault`, `branch.autoSetupRebase`, `core.excludesFile`. With such a key in `artifacts/sources/<component>/.git/config`, `get_source_commit_hash()` fails with "Cannot determine source commit hash", and the reason (which key) is only in the chained exception. Worth one sentence in the commit message, and the key name in the error text.
- **IPv6 literal URLs** (`https://[2001:db8::1]/x.git`) are rejected because the check for remote-helper syntax is `"::" in url`. Narrowing it to `^[A-Za-z0-9+.-]+::` would avoid that.
- **`core.worktree`** stays on the allow-list (git writes it for submodules). At top level it could redirect `status` to another directory; with `--work-tree` on the command line it no longer has any effect.
- By reading only: the remaining hunks (`VALIDSIG` primary-key field, `head --bytes=100M`, key and certificate name checks, quoting in `FetchPlugin`) are the same as the earlier E4 patch plus its earlier reviewer fixup; I diffed the two trees and found only additions.

### Placement and wording

`02-outside-threat-model-worth-fixing` is right: the attacker must already control the fetch executor, the builder is not part of a normal Qubes installation, and the worst case is the builder host, not dom0 of a user. Until the fixup is in, the commit message and `SUMMARY.md` must not say that a compromised fetch executor "cannot trigger command execution"; the accurate statement is "hostile keys in `.git/config` and `.git/modules/**/config` are rejected".

---

## 3. `qubes-builderv2-github.patch` — NEEDS-CHANGE

**In one sentence:** the "upload several distributions at once" command suggested by the build report did not work, and `notify_issues.py` runs nine `git` commands on the builder host inside a tree that came out of the fetch executor.

### What I confirmed

| Item | Result | Where |
|---|---|---|
| `Upload-component … vm-trixie,vm-fc42` (the form `templates/message-build-report` line 17 suggests) is refused by upstream `utils/parse-command` | yes: `BadCommandError: invalid character in command` | `logs/builderv2-github-checks.log`, `OBSERVED[base]` |
| Upstream passes one `--distribution` flag per name to an option declared `nargs="+"`, so only the last name survives | yes: `argparse` sees `['vm-fc42']` for `vm-trixie vm-fc42` | same |
| With the patch, single, `all`, space-separated, comma-separated and mixed lists are accepted and all names arrive | yes, 5 of 5 | same, `OBSERVED[post]` |
| Malformed lists are refused (`a,`, `,a`, `a,,b`, `all,a`, `all a`, `a,-x`, `a ,b`, shell metacharacters) | yes, 9 of 9 | `tests/builder/test_fable_bvg_extra.py` |
| A comma is still refused in every other command and in the first four fields of `Upload-component` | yes, 3 of 3 | same |
| Carbon's regression tests on the patched tree | 9 passed | `logs/builderv2-github-checks.log` |
| `mypy` (project `mypy.ini`, matching `qubes-builderv2` tree on the path, as upstream CI does) | `Success: no issues found in 4 source files`, with and without the patch | same |
| `black -l 80` | all `.py` files clean. `utils/parse-command` (no `.py` suffix) is reported, and it is reported for the unpatched file too; some lines the patch adds there are longer than 80 columns. | same |
| Upstream pytest, 7 files, upstream's own fixture (it clones `qubes-builderv2` `main` over the network) | 30 passed, 6 failed, 13 errors, and exactly the same 19 ids for the unpatched tree, the patched tree and the patched tree with my fixup. The one-line reasons are `Command failed`, `ValueError`, `FileNotFoundError` and two failed assertions; I did not dig further because they are the same without the patch. The 13 errors include all 6 tests of `tests/test_notify.py`, so upstream's own tests of `notify_issues.py` did not run here. | same |
| `bash -n` and `shellcheck` on `rpc-services/qubesbuilder.TriggerBuild` | clean | same |

I could not reproduce Carbon's "29/29": my selection gives 30 passing tests and 19 that cannot run in my container either way. Same conclusion as for patch 2: nothing that passes without the patch fails with it.

### The problem

`_run_safe_git()` in `githubbuilder/notify_issues.py` is a copy of the helper from patch 2 and has the same gap. Probe (`tests/builder/test_fable_bvg_extra.py`): `<source>/.git` is an empty directory, the repository files and a `config` with `log.showSignature = true` and `gpg.program = <script in the tree>` sit in `<source>`; the newest commit carries a `gpgsig` header.

| Tree under test | `_run_safe_git(<source>, ["log", "-n", "1", "--pretty=format:%H"])` (the command of `get_current_commit()`) | Script from the tree ran on the host |
|---|---|---|
| patch | returns the commit id | **YES** |
| patch + fixup | returns nothing (`not a git repository`) | no |

The helper does not exist upstream, so there is no "unpatched" row for this probe; upstream runs the same `git log` with no protection at all.

### Exact minimal change

```diff
--- a/githubbuilder/notify_issues.py
+++ b/githubbuilder/notify_issues.py
@@ -213,6 +213,10 @@ def _run_safe_git(source_dir: Path, git_args: list[str]) -> bytes:
         [
             "git",
             "--no-pager",
+            "--git-dir",
+            str(resolved / ".git"),
+            "--work-tree",
+            str(resolved),
             "-c",
             "core.fsmonitor=false",
             "-c",
```

Re-test with the fixup: probe clean, my honest-tree test of `log`, `describe` and a commit range still passes, Carbon's 9 tests pass, `mypy` clean, upstream pytest ids unchanged.

### Notes that do not block

- The nested-repository layout (K4 in section 2) does not apply here: this file only runs `log`, `describe` and `rev-list`, which do not start git inside nested repositories.
- `_run_safe_git()` discards git's exit status and stderr. For a rejected tree the callers see empty output and carry on (for example "No version tags found"). That is fail-closed, but the operator gets no hint why.
- By reading only: the webhook change (compare as UTF-8 bytes with `hmac.compare_digest`, the `Reponse` typo, `debug=False`), `autoescape=True` in `combine-status.py`, and the `TriggerBuild` name check are the earlier E4 patch plus its earlier reviewer fixup; I diffed the trees and the unified patch only adds to them.

### Placement and wording

`02-outside-threat-model-worth-fixing` is right, for the same reasons as patch 2. The multi-distribution part is a plain functional bug with no security content and should be labelled that way.

---

## 1. `qubes-mirage-firewall.patch` — NEEDS-CHANGE

**In one sentence:** with qubes-mirage-firewall as the firewall qube, a qube with ordinary "allow" rules can send packets to the other qubes behind the same firewall (stock `sys-firewall` drops them: `oifgroup 2 counter drop` in `qubes-ipv4.nft`, unless the admin adds a rule to `custom-forward`), and rules that follow a gap in the rule numbering are silently ignored.

### What I confirmed

| Item | Result | Where |
|---|---|---|
| Upstream's build recipe, unmodified, in the upstream-pinned container, on the **unpatched** tree | `a2be6be545…`, equal to upstream's `qubes-firewall.sha256`. This is the control: my environment reproduces upstream. | `logs/mirage-unikernel-build-base.log` |
| Same recipe on the **patched** tree | `734b64accd5c17fa01f12829057f1f333ea9f4c489285642031c3b934956401a`, equal to the value the patch writes into `qubes-firewall.sha256` | `logs/mirage-unikernel-build-post.log` |
| Upstream's formatting job (OCaml 4.14.2, `ocamlformat` 0.27.0, `--inplace` on every `.ml`/`.mli`, then "is the tree modified?") | not modified, for the unpatched and the patched tree | `logs/mirage-ocamlformat.log` |
| Carbon's 18 scenarios, rebuilt by me (`dune`, warnings as errors) for both trees | every line of Carbon's two logs reproduces. Unpatched: 3 frames from qube A arrive on qube B's interface; rules after a numbering gap are ignored; the main loop dies on an assertion when both interfaces of an HVM disappear together; a new qube that reuses an address receives the old qube's inbound packet. Patched: none of these. | `logs/mirage-pipeline-carbon-{base,post}.log` |
| The unified patch contains the earlier E3 patch and its earlier reviewer fixup completely | yes; diffing the two trees shows changes only in `dao.ml`, `dispatcher.ml`, `my_nat.ml`, `rules.ml` and the hash file, all additions for MF-1, MF-1c, MF-2 and the NAT clean-up | `work/compose-mirage-e3` |
| `mirage-nat` 3.1.0 really leaves the inbound half of a mapping in place after `remove_connections` | yes, by reading `mirage_nat_lru.ml` lines 111-133 in the pulled sources, and by Carbon's M7 scenario | `logs/mirage-pipeline-carbon-base.log` |

All pipeline results are source-bound: the real `dispatcher.ml`, `rules.ml`, `dao.ml`, `client_eth.ml`, `my_nat.ml`, `my_dns.ml` against the pinned libraries, with stand-ins for the network device, XenStore and QubesDB. The unikernel was built, not booted. No packet was sent on a Xen system.

### Extra scenarios I added (`tests/mirage_pipeline_fable/`)

| Scenario | upstream | patch | patch + fixup |
|---|---|---|---|
| X1 legitimate inbound ICMP for a NATed flow reaches the client (time-exceeded from a hop for UDP, unreachable for TCP, echo reply, time-exceeded quoting an echo) | 4 of 4 delivered | 4 of 4 | 4 of 4 |
| X2 qube A (its own rules: deny everything) sends the firewall a forged ICMP error that quotes qube B's NATed packet | **delivered to B** | dropped | dropped |
| X3 README "Configure firewall with OpenBSD-like netvm": reply from an Internet host | delivered | delivered | delivered |
| X3 same set-up: reply whose source is the netvm's own address | delivered | **dropped** | delivered |
| X4 cost of one more flow when the NAT table is full (host-native code, only the ratio means something) | 4.9 µs | 6.3 µs | 6.5 µs |
| X5 rule-reading corner cases | see below | | |

X1 matters because the patch adds a second table that every inbound packet must match; a mistake there would silently break path-MTU discovery. It does not.

X2 is a bonus of the patch that nobody claimed: the same guard that stops the "pre-seeded NAT" trick also stops this injection. In my test qube A reads the NAT port from the uplink capture; a real attacker would have to guess that 16-bit port and B's remote endpoint. So: demonstrated with lab assistance, not an unassisted attack.

X5, patched tree: `policy=drop` alone drops; a gap `0000`–`0007` then `0008=accept` forwards (upstream: dropped); order across gaps is kept; a 5-digit key or `policy=bogus` blocks everything; rules written for one client address are not read for another address that is a string prefix of it (`…0.1` next to `…0.12`). One behaviour change to know about: `policy=accept` with no numbered rule now forwards (upstream: dropped). That matches the Linux agent (`qubesagent/firewall.py` appends the policy as last rule), and dom0 of R4.3 always writes `drop` (`qubes/firewall.py`, property `policy`).

### The problem

`README.md` documents a set-up where the netvm is itself a client of the firewall ("AppVMs -> qubes-mirage-firewall <- OpenBSD", started with `--ipv4=… --ipv4-gw=…`). In that set-up `client_handle_ipv4` hands a packet whose source is the netvm's own address to `ipv4_from_client`. The new guard there drops every NAT-translated packet whose destination is a client. For this one sender that is ordinary return traffic: answers from the netvm itself (DNS or NTP served by the netvm, ping to the gateway) and ICMP errors the netvm generates, which includes "fragmentation needed". Upstream delivers them; the patch drops them (X3).

Smaller, same lines: the debug message of the guard contains a run of 22 spaces, left over from a line-continuation inside the string.

### Exact minimal change

```diff
--- a/dispatcher.ml
+++ b/dispatcher.ml
@@ -326,14 +326,12 @@ let ipv4_from_client resolver dns_servers t ~src packet =
       | Some frame -> (
           let (`IPv4 (frame_ip, _)) = frame in
           match classify t (Ipaddr.V4 frame_ip.Ipv4_packet.dst) with
-          | `Client _ | `Firewall ->
+          | (`Client _ | `Firewall) when src#other_ip <> t.config.netvm_ip ->
               Log.debug (fun f ->
-                  f
-                    "Dropped translated client packet addressed to \
-                     internal                      host %a"
+                  f "Dropped translated client packet to internal host %a"
                     Nat_packet.pp frame);
               Lwt.return_unit
-          | `NetVM | `External _ ->
+          | `Client _ | `Firewall | `NetVM | `External _ ->
               forward_ipv4 t frame (* Some existing connection or redirect *))
       | None -> (
           (* No existing NAT entry. Check the firewall rules. *)
--- a/qubes-firewall.sha256
+++ b/qubes-firewall.sha256
@@ -1 +1 @@
-734b64accd5c17fa01f12829057f1f333ea9f4c489285642031c3b934956401a  dist/qubes-firewall.xen
+00b588cbdaa426a702e8e81aa7c61512c95f14c373de5beec6f193f1dd39772a  dist/qubes-firewall.xen
```

The test `src#other_ip <> t.config.netvm_ip` is the same test upstream uses a few lines further down (`client_handle_ipv4`) to recognise "this client interface is our netvm". An ordinary client cannot have that address: the address of an interface comes from XenStore, which dom0 writes.

Re-test with the fixup: two separate builds both give `00b588cb…` (`logs/mirage-unikernel-build-fix-run1.log`, `logs/mirage-unikernel-build-fix.log`); Carbon's 18 scenarios give output identical to the patched tree; X2 still dropped; X3 delivered; formatting job reports "not modified".

### Notes that do not block

- **Inter-client forwarding is removed, not made opt-in.** Since 2020 (commit `87df5bd`) upstream evaluates the sender's rules for client-to-client packets. After the patch there is no way to allow it. That is the stock Qubes behaviour, but it is a behaviour change for anyone who relies on it and upstream may ask for a switch. The commit message says "by default"; "always" is the accurate word.
- **MF-2 is a correctness bug, not a bypass.** By reading: with a default-drop rule list, cutting the list short can only block more. The logs agree (unpatched: allowed traffic is dropped). It should be described as "rules after a gap are ignored, so allowed traffic is blocked".
- **Address takeover keeps NAT state.** When an interface goes away and another interface with the same address takes over in the same scheduler turn, the patch keeps the NAT mappings. That is what an HVM and its stubdomain need. It assumes dom0 never gives one address to two different running qubes.
- **Table-full cost.** The owner table is scanned when it reaches `max_entries`. Measured cost at a full table is about 1.3 times upstream, so no cliff.
- The Salt file is byte-identical to the earlier E3 result. I did not run it through Salt again in this review.

### Placement and wording

`02-outside-threat-model-worth-fixing` is right: qubes-mirage-firewall is a community alternative that a user installs deliberately; it is not in a default Qubes installation. Carbon's `SUMMARY.md` and the table in their `review.md` say "confirmed end-to-end" for this patch without the qualifier that the header of their own `vt.ml` carries. Please add it there too: "source-bound functional test with stand-in network, XenStore and QubesDB modules; the unikernel was built but not booted; not a live Qubes run".

---

## 4. `qubes-app-split-git.patch` — NEEDS-CHANGE

**In one sentence:** split-git promises that a development qube only ever accepts git tags signed by a trusted key, and upstream breaks that promise in three ways (a lying source qube can re-label objects the client already has, revoked and expired keys are accepted, and the service scripts read outside `~/QubesGit`).

### What I confirmed

My own end-to-end harness (`tests/splitgit_e2e/`): real `git`, real `gpg`/`gpgv`, the tree's `git-remote-qrexec` as the client and the tree's `qubes-rpc/git.*` as the source qube; only qrexec is a stand-in. Run on Debian 13 (git 2.47.3, gpgv 2.4.7, `/bin/sh` = dash, no `gpgv2`, so the `TagVerifier` class) and Fedora 42 (git 2.54.0, gpgv 2.4.9, `/bin/sh` = bash, `gpgv2` present, so the `LegacyTagVerifier` class). Verdicts are identical on both.

Upstream as shipped refuses every fetch, because the client sends the object id without a newline and the service's `read` then fails. To see what upstream would do otherwise, the column "upstream + newline" runs the unpatched tree with a newline appended in the stand-in.

| Case | upstream | upstream + newline | patch | patch + fixup |
|---|---|---|---|---|
| A1 fetch a signed tag, linear history | refused | accepted | accepted | accepted |
| A2 signed tag on a merge commit | refused | **fails** (git: remote did not send all necessary objects) | accepted | accepted |
| A3 signed tag on 1100 commits | refused | **fails** (`RecursionError`) | accepted | accepted |
| A4 signed tag, commit with the empty tree | refused | **fails** (`ValueError`) | accepted | accepted |
| A5 default HEAD-only mode | refused | accepted | accepted | accepted |
| B1 control: key not in the client keyring | refused | refused | refused | refused |
| B2 key in keyring, primary key revoked | refused | **ACCEPTED** | refused | refused |
| B3 key in keyring, primary key expired | refused | **ACCEPTED** | refused | refused |
| B4 key in keyring, signing subkey revoked | refused | **ACCEPTED** | refused | refused |
| B5 key in keyring, signing subkey expired | refused | **ACCEPTED** | refused | refused |
| C1 source re-advertises the old signed tag `v1` under the name `v9`; client already has `v1` | **forged ref created** | **forged ref created** | refused | refused |
| C2 source advertises an unsigned commit the client already has as tag `v9` | **forged ref created** | **forged ref created** | refused | refused |
| D `git.List` with argument `..`, `.` or empty | **lists the tag of `~/.git`** | same | exit 1 | exit 1 |
| D `git.Fetch` given `refs/heads/side` instead of an object id | **serves the commit** | same | exit 1 | exit 1 |
| D remote `qrexec://-T/repo` | `-T` is handed to `qrexec-client-vm` as its first argument (the real tool reads that as an option) | same | refused in the helper | refused in the helper |
| D repository named `gtk+` | works | works | **refused** (client and service) | works |
| D target `@dispvm:dvm` or `uuid:…` | reaches qrexec | reaches qrexec | **refused** | reaches qrexec |
| E `list_head_only=0`, repository with a current valid tag and two old tags the client cannot verify (unknown key, expired key): fetch the valid tag | refused | accepted | **refused, listing fails** | accepted, the two old tags are not listed |
| E same with a lightweight and an unsigned annotated tag next to the valid one | refused | refused | accepted | accepted |

Logs: `logs/splitgit-e2e-{base,base-shim,post,fix}-{deb13,f42}.log`.

For B2–B5 the logs also show plain `gpgv` on the same tag: exit status 0 with `REVKEYSIG` or `EXPKEYSIG` on the status line. So the claim "gpgv exits 0 for revoked and expired keys and subkeys" is confirmed, and refusing them matches what `git verify-tag` does.

C1 and C2 are worth a plain sentence, because they work on upstream **as shipped** (git does not ask the helper for an object it already has, so the broken `git.Fetch` is never reached): a source qube that is allowed to answer `git.List` can make the client create a tag ref of its choosing that points at any object the client already holds.

Other checks:

- `PYTHONWARNINGS=error PYTHONDEVMODE=1` on Python 3.13: upstream prints `DeprecationWarning: There is no current event loop`; the patched helper prints nothing. I had no Python 3.14 interpreter, so the "Python 3.14" claim is confirmed only as "no deprecation warning on 3.13 with warnings turned into errors".
- `shellcheck -s sh`: one note in the patched `git.Fetch` (SC2295, unquoted pattern in `${objid%…}`); `dash -n` and `bash --posix -n` clean.
- The repository has no test suite and no linter job of its own beyond the shared Qubes CI include.

### The problems

1. **Names that work today are refused.** The patch adds `VALID_REPO_PATH_RE = ^[A-Za-z0-9._-]+$` and a matching `case` in both service scripts. `+` is legal in a qrexec service argument and in a directory name, and upstream serves `gtk+` fine. `VALID_VMNAME_RE` refuses `:`, so `@dispvm:NAME` and `uuid:…` targets no longer work. The earlier reviewer fixup for the E3 patch already corrected this for `+` and `@dispvm:NAME`; the unified patch took the rest of that fixup and left this part out (`work/compose-qubes-app-split-git`).
2. **One unverifiable tag disables `list_head_only=0`.** To close C1/C2 the patch verifies every advertised tag while listing, and any failure aborts the listing. A long-lived repository normally has old tags made with keys that have since expired or that the client never imported. With the patch nothing can be fetched from such a repository in this mode, although the requested tag is perfectly valid. Lightweight and unsigned annotated tags are already skipped with a warning; tags whose signature is not accepted should be treated the same way. A tag that is skipped is never advertised to git, so C1/C2 stay closed. In the default HEAD-only mode a failure stays fatal.
3. The SC2295 note.

### Exact minimal change

```diff
diff --git a/git-remote-qrexec b/git-remote-qrexec
index 5d8b555..81b6b80 100755
--- a/git-remote-qrexec
+++ b/git-remote-qrexec
@@ -56,8 +56,9 @@ ALLOWED_IN_OBJECT_ID = set(string.hexdigits.encode('ascii'))
 ALLOWED_IN_TAG_NAME = set(
     (string.ascii_letters + string.digits + '.-_').encode('ascii'))
 
-VALID_VMNAME_RE = re.compile(r'^(?:@[A-Za-z0-9_-]+|[A-Za-z0-9][A-Za-z0-9_-]*)$')
-VALID_REPO_PATH_RE = re.compile(r'^[A-Za-z0-9._-]+$')
+VALID_VMNAME_RE = re.compile(
+    r'(?:@[A-Za-z0-9_.:-]+|[A-Za-z0-9][A-Za-z0-9_.:-]*)\Z')
+VALID_REPO_PATH_RE = re.compile(r'[A-Za-z0-9._+-]+\Z')
 
 TIMEOUT = 5  # in seconds, for single qrexec call
 
@@ -384,7 +385,15 @@ class Remote:
                     and BEGIN_PGP_SIGNATURE not in untrusted_tag.content):
                 logging.warning('ignoring unsigned annotated tag %s', tag)
                 continue
-            await self.verify_tag(untrusted_tag=untrusted_tag)
+            try:
+                await self.verify_tag(untrusted_tag=untrusted_tag)
+            except VerificationError:
+                if self._list_head_only:
+                    raise
+                # One tag made with a key that is unknown, expired or revoked
+                # must not make every other tag of the repository unusable.
+                logging.warning('ignoring tag %s: signature not accepted', tag)
+                continue
             self._verified_tags[(tagid, tag)] = untrusted_tag
             ret.append([commitid, tagid, tag])
 
diff --git a/qubes-rpc/git.Fetch b/qubes-rpc/git.Fetch
index b59c34a..8b9bbec 100755
--- a/qubes-rpc/git.Fetch
+++ b/qubes-rpc/git.Fetch
@@ -23,13 +23,13 @@ set -eu
 
 arg=${QREXEC_SERVICE_ARGUMENT-}
 case "$arg" in
-    ""|.|..|*[!A-Za-z0-9._-]*)
+    ""|.|..|*[!A-Za-z0-9._+-]*)
         exit 1
         ;;
 esac
 
 IFS= read -r objid || [ -n "${objid-}" ]
-objid=${objid%$(printf '\r')}
+objid=${objid%"$(printf '\r')"}
 case "$objid" in
     ""|*[!0-9a-fA-F]*)
         exit 1
diff --git a/qubes-rpc/git.List b/qubes-rpc/git.List
index 72d5fad..e347bd9 100755
--- a/qubes-rpc/git.List
+++ b/qubes-rpc/git.List
@@ -23,7 +23,7 @@ set -eu
 
 arg=${QREXEC_SERVICE_ARGUMENT-}
 case "$arg" in
-    ""|.|..|*[!A-Za-z0-9._-]*)
+    ""|.|..|*[!A-Za-z0-9._+-]*)
         exit 1
         ;;
 esac
```

Re-test with the fixup: every row of the table as shown in the last column, on both distributions; `shellcheck` clean.

### Notes that do not block

- Listing now costs one `git.Fetch` round trip and one `gpgv` run per tag. For a repository with hundreds of tags and `list_head_only=0` that is slow; the default mode is unaffected.
- In HEAD-only mode, if `HEAD` carries two tags and one of them cannot be verified, the whole listing fails. Upstream let the user fetch the good one by name. I left this strict on purpose; it is a judgement call.

### Placement and wording

`02-outside-threat-model-worth-fixing` is right: a contrib package that a user installs and wires up with their own qrexec policy. The findings are real and specific; the write-up should say "a source qube allowed to answer `git.List`" rather than "an attacker", and should say that upstream as shipped cannot fetch at all, because that bounds who is affected today.

---

## 5. `qubes-gui-agent-windows-gw1.patch` — PASS

**In one sentence:** after the desktop resolution is made smaller from inside Windows, the GUI agent announces the old, larger size and reads past the end of its grant-reference array while sending it to the GUI daemon.

### What I confirmed

| Item | Result | Where |
|---|---|---|
| Applies with `git am --whitespace=error` on `e32cf3a072` (`v4.2.3`) | yes | `logs/git-am.log` |
| Applies after the `s7` patch, and `s7` applies after it; same resulting tree | yes | `logs/git-am-gw1-stacked.log` |
| Carbon's harness, re-run by me from my own clones (`ShareFramebuffer`, `SendScreenGrants`, `StartFrameProcessing` cut out of the real files; `-Wall -Wextra -Werror -fsanitize=address,undefined`; gcc 13.3 and clang 18.1) | see next table | `logs/gw1-carbon-harness.log` |

| Case (real size after the change, stale size in the globals) | upstream | patch | `s7` + patch |
|---|---|---|---|
| same size | 2025 grants sent, 1920x1080 announced | same | same |
| shrink to 800x600 | **ASan: heap-buffer-overflow, READ of size 8100, 0 bytes after a 1876-byte region** | 469 grants, 800x600 | same as patch |
| grow to 2560x1440 | 2025 of 3600 grants sent, 1920x1080 announced | 3600 grants, 2560x1440 | same as patch |
| globals changed between allocation and send, to a larger size | **ASan: same over-read** | 469 grants, 800x600 | same as patch |
| globals changed between allocation and send, to a smaller size | 469 of 3600 grants, 800x600 announced | 3600 grants, 2560x1440 | same as patch |

Same results with both compilers.

By reading the real source:

- `SendScreenGrants` has exactly one caller. After the patch the grant count, the announced width and height and the array all come from one `CAPTURE_CONTEXT`, so they cannot disagree, whatever another thread does to the globals.
- `g_ScreenWidth` and `g_ScreenHeight` were written in one place only (`SetVideoMode`). The patch also writes them from the capture size. Effect: after an in-guest resolution change the agent now knows the real size, so seamless mode asks for the host resolution again where it used to do nothing. That cannot loop: `SetVideoMode` returns "No change" when the chosen mode equals the globals.
- The new size can never be zero on the success path (a zero-size framebuffer allocation fails first), so the existing divisions by `g_ScreenWidth` are not made worse.
- Widening `FRAMEBUFFER_PAGE_COUNT` to `size_t`: `PAGE_SIZE` is the plain constant `0x1000`, so the mask in `ALIGN` sign-extends correctly on 64-bit. No change for real resolutions.

### Notes that do not block

- **"Race" is a simulation.** The harness changes the globals inside the `SendWindowCreate` stand-in, on the same thread. That shows the interleaving is harmful and that the patch is immune to it. It is not a test with two threads. Carbon's text ("a concurrent `SetVideoMode` … still triggered ASan") should say "a simulated interleaving".
- **Not built for Windows.** Nobody compiled the patched files with MSVC. The project builds with warning level 4 and warnings as errors. By reading I expect no new warning (same integer types as before, one widened macro), but that is an expectation, not a result.

### Placement and wording

`02-outside-threat-model-worth-fixing` is right. The bytes read past the array are sent to the GUI daemon, which is on the more trusted side, and the daemon checks the count against the announced size; what is left is a crash or a garbled window inside the Windows qube. Carbon's label "source-bound sanitizer test; not tested on Windows" is accurate and must stay on anything published.

---

## What this review did not do

- No live Qubes OS test, no dom0 access, no statement about the lab's package versions.
- No boot of the mirage unikernel, no real qrexec call, no Windows build, no real compromised fetch executor.
- No Salt run of the mirage `.sls` file and no line-by-line re-review of the E3/E4 parts that an earlier review already covered; for those I only checked that the unified patches contain them unchanged or extended.
- Carbon's test counts "211/211" and "29/29" were not reproduced as numbers (different test selection); the with/without comparison was.

## Files

```
review.md                         this file
fixups/*.review-fixup.diff        the four exact changes, each applied and re-tested
tests/                            scripts and harnesses used (Carbon's are copied unchanged under *_carbon/)
logs/                             raw output of every run quoted above
clones/*-{base,post,fix}          upstream HEAD, patch under review, patch + fixup
SHA256SUMS.txt                    hashes of this file, the fixups and the five reviewed patches
```

Container images used (local podman storage on the lab host):

| Image | What it is | Used for |
|---|---|---|
| `localhost/verify-fable-v3u-mirage-builder` | built by me from upstream's unmodified `Dockerfile`; every layer came from the cache of an image an earlier review had built from the same file | unikernel builds, pipeline harness |
| `localhost/verify-fable-e3-ocamlformat` | existing image with OCaml 4.14.2 and `ocamlformat` 0.27.0 | formatting job |
| `localhost/verify-fable-e3-git-deb13`, `…-git-f42` | existing Debian 13 and Fedora 42 images with git, GnuPG, Python, dash | split-git end-to-end |
| `localhost/verify-fable-v3u-builder-fc42` | built by me (`work/builder-imgctx/Containerfile`): Fedora 42 with the test dependencies of both builder repositories, `black` 24.4.2, `mypy` 1.17.1, ShellCheck 0.10.0 | builder checks |
