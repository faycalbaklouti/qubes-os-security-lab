# Round-2 adversarial verification of lane C3 (community Salt, Ansible and split tools)

Reviewer: `anthropic/claude-fable-5-2` (skeptical QA + security verifier; the same reviewer as Round 1).
Scope: the 12 unified patches, `SUMMARY.md` and `coverage.md` in `lane-c3-round2/`, checked against every item of my Round-1 review (`verify-fable-c3/review.md`) and against what was merged from the second reviewer (`verify-carbon-c3/review.md`).
Workspace: `verify-fable-c3-r2/` (raw traces in `logs/`, test code in `tests/`, two small diffs in `fixups/`).

## 1. Bottom line

**11 of the 12 patches pass. One needs a small change: `Rudd-O__qubes-pass` (3 lines, not a security problem, tested fixup attached). With that fixup applied it is 12 of 12.**

- **Every Round-1 defect is fixed.** The five patches that broke ordinary use in Round 1 (screenshooter, shaker, ansible-qubes, git-remote-qubes, qubes-pass) now do what upstream does in every normal case I ran, and the incomplete shared-folders fix now holds: 0 escapes in 400 racing reconnects, also against the real file server.
- **The mechanical checks are clean:** 12 of 12 checksums, 12 of 12 `git am --whitespace=error`, the right author, exactly one `Co-authored-by` trailer, and **0 file-mode changes** (Round 1 had 7).
- **`SUMMARY.md`:** all 9 withdrawals are in place and 24 of the 25 corrections are done. Correction 24 (how the evidence is described) is only partly done, and Round 2 introduced a few new inaccuracies. The two that matter: the test counts do not match the lane's own logs (58 and 64, not 61 and 67), and the evidence table credits the lane's `tests/` and `logs/` with several runs that exist only in the reviewers' workspaces. Details in section 6.
- **Placement is right:** all 12 in `02-outside-threat-model-worth-fixing`, 0 QSBs, and the `03` cross-reference is model-only and leaves out qusal WireGuard.
- **The Round-1 open item is closed.** I built the real `qfsd` file server and ran it behind the real server script, and I mounted it with the real Linux kernel 9p client in a throwaway VM. `qfsd 0 1 .` works.

Three things I found in this round that Round 1 did not have:

1. **qubes-pass, from merging both reviewers' fixes:** entry names containing `*`, `?` or `[` (for example `Gmail [work]`), a trailing slash (`qvm-pass mv web/site archive/`) and, in the C locale, a GPG user ID without ASCII letters are now refused. All of them worked upstream, and none of the refusals is needed once globbing is switched off, which the patch also does. This is why the patch is `NEEDS-CHANGE (minor)`.
2. **shared-folders, a remaining way around the new check:** a client that holds two overlapping grants (a folder and one of its subfolders; tested with two permanent grants) can still reach a directory outside, if a symlink pointing outside already exists in the outer folder. Upstream has the same hole, so the patch does not make anything worse, but the summary must say that this case is not closed.
3. **qusal, portability:** the new address check uses a feature that Debian 12's `mawk` does not have. On a Qubes template `awk` is always `gawk`, so stock systems are fine. An optional, tested fixup removes the dependency.

The second reviewer's Round-2 review approves 12 of 12 and does not mention these three items. The only difference in verdict is item 1; section 8 says why.

Nothing in this review is a live Qubes OS trace. dom0 and the lab VM were not touched.

## 2. Verdict ledger (12 of 12 patches)

`pre` = upstream `HEAD`, `r1` = the Round-1 lane patch, `r2` = the Round-2 patch. Every "fixed" below was seen as `r1` failing and `r2` passing in the same test run.

| # | Patch | Round-1 verdict and worst problem | Is it fixed in Round 2? | New in Round 2 | Round-2 verdict |
|---|---|---|---|---|---|
| 1 | `nil0x42__qubes-screenshooter` | NEEDS-CHANGE (blocking): no screenshot could be sent to any qube | Yes. With the real dom0 `qvm-move-to-vm`, the real `qvm-run` parser and real `xclip`, both scripts transfer and fill the clipboard for `work` and `debian-12.1`. Missing ImageMagick still aborts. | Also works when the active-window property has one value. Names longer than 31 characters or not starting with a letter are refused (that matches Qubes rules). | **PASS** |
| 2 | `unman__shaker` | NEEDS-CHANGE (blocking): `setup_mutt.sh` configured nothing | Yes. Same result as upstream for IMAP and POP3 except one marker line; passwords are no longer in any process argument list; `^`, `&`, `\` are written verbatim; file mode 600. Dotted qube names and `@default` work again. | The pinned GitHub CLI key is the current one, byte-identical to the key GitHub publishes, and the current `gh` RPM verifies with it. Repository names such as `project.git` are new functionality. | **PASS** |
| 3 | `Rudd-O__ansible-qubes` | NEEDS-CHANGE (blocking): any remote I/O error hung the controller forever | Yes. The error arrives at once as the right `OSError` subclass, also for non-ASCII paths, and the same connection keeps working afterwards. `make test`: 11, 5 and 3 probes pass. | `@dispvm`, `@dispvm:NAME`, `@default`, `uuid:` accepted. `qrun --proxy` staging now also works when the proxy's shell is `dash`. | **PASS** |
| 4 | `Rudd-O__git-remote-qubes` | NEEDS-CHANGE (blocking): `git clone` hung on a non-ASCII repository path | Yes. Clone, push and fetch work in all four pairings of upstream and patched client and server, for six path forms and three server locales. Dotted names, `@default`, `@dispvm:NAME` work. | none | **PASS** |
| 5 | `Rudd-O__qubes-pass` | NEEDS-CHANGE (blocking): `qvm-pass init "Name With Space"` rejected; `CLIP_TIME` check ran before `die` existed | Yes, all Round-1 items. | Three new refusals of things that worked upstream (see item 1 above). | **NEEDS-CHANGE (minor)**, fixup attached |
| 6 | `Rudd-O__qubes-shared-folders` | NEEDS-CHANGE (fix incomplete): the escape could be won by racing, 13 of 400 | Yes. 0 of 400 in the Round-1 harness and 0 of 400 against the real `qfsd` (the Round-1 patch: 10 of 400; upstream: 41 of 400). | Dotted qube names work end to end. A two-grant case is still open (see item 2 above). `p9` 0.3.3 is not on crates.io. | **PASS**, with one sentence to add to the summary |
| 7 | `raffaeleflorio__qubes-url-redirector` | NEEDS-CHANGE: saved settings were reset when the default qube name had a dot | Yes. Dotted names, `@dispvm:deb-12.1-dvm`, `$default` are kept and forwarded; hostile messages are still refused. | `uuid:` targets are not accepted (upstream forwarded anything). | **PASS** |
| 8 | `codewhitesec__qubes-keepass` | NEEDS-CHANGE: the hotkey did nothing for a qube with a dot in its name | Yes. | The hotkey now also works when the window manager publishes two values (as xfwm4 does); upstream and Round 1 did nothing there. | **PASS** |
| 9 | `kushaldas__qubes_ansible` | NEEDS-CHANGE: hosts with a dot failed with `ValueError` | Yes. `ping`, `copy`, `fetch`, root user and pipelining pass with real `ansible-core`; `"work\n"` is refused now. | none | **PASS** |
| 10 | `ben-grande__qusal` | NEEDS-CHANGE: two helpers rejected dotted names; one undisclosed behaviour change | Yes, both. With no `DNS =` line everything is blocked again, as upstream does. | The new address check needs `gawk` (see item 3 above). A config whose only `DNS =` value is invalid now blocks all forwarding, not only DNS (stated in the commit message). | **PASS**, optional fixup attached |
| 11 | `unman__qubes-sync` | NEEDS-CHANGE (minor): `munge symlinks` broke legitimate links | Yes. The tree is byte-identical to my Round-1 fixed tree. | none | **PASS** |
| 12 | `3hhh__qcrypt` | NEEDS-CHANGE (minor): key IDs starting with `_` or `+` were locked out | Yes. The tree is byte-identical to my Round-1 fixed tree. | none | **PASS** |

## 3. How I tested, and what each result is worth

For each repository I built three trees from scratch: `pre`, `r1` and `r2` (fresh `--no-hardlinks` clones, patches applied with `git am`). I re-ran every Round-1 test on all three, so each log shows upstream's behaviour, the Round-1 defect and the Round-2 result side by side. I then added tests for everything that came from the second reviewer, and for the Round-1 open item.

The Round-2 trees differ from my Round-1 fixed trees in few places (`qcrypt` and `qubes-sync`: not at all). I read every differing line; the diffs are in `interdiff/`.

Tools were real: `git` 2.39, `gpg` 2.2 and 2.4, `pass` 1.7.4, `rsync` 3.5 daemon, `ansible-core` 2.18.20, Salt 3007, `nft` 1.0.6, ImageMagick 7.1, `xprop`/`xclip` under Xvfb, `rpm` 4.20 with rpm-sequoia, `gawk`, `mawk`, busybox `awk`, Node 18, Rust 1.100. Every test ran in a rootless container without network (Debian 12 as a template stand-in, Fedora 41 as a dom0 stand-in), except the kernel-client test, which ran in a throwaway QEMU/KVM guest without a network card. Only four steps used the network, all on the host and all read-only: `git ls-remote` for freshness, fetching GitHub's keyring and release digest, fetching the `p9` crate and its packaging patches, and one `cargo metadata` call against the crates.io index.

| Tier | Meaning | Used for in this round |
|---|---|---|
| A. Real tool end to end | Real client, server and third-party tool; only the qrexec hop is a stand-in | all 12 patches; new: the real `qfsd` (Rust) with a raw 9P2000.L client, `rpmkeys` against the real `gh` RPM |
| A+. Whole product in one throwaway VM | Real Linux kernel 9p client, real client program, real dom0 programs, real server script, real `qfsd`; qrexec hop is a stand-in and all three roles share one guest | shared-folders only |
| B. Namespace model | Real kernel routing, real `nft`, real packets between network namespaces laid out like a Qubes service qube | firewall and DNS files of qusal and shaker, rsync reachability |
| C. Real upstream Qubes code as the peer | The upstream script or parser, unmodified | dom0 `qvm-move-to-vm`, `qvm-open-in-vm`, the `qvm-run` argument parser, the qrexec policy parser |
| D. Source reading | Upstream source | Qubes name rules, `qrexec-client-vm` option parsing, the `gawk` dependency of `qubes-core-agent`, xfwm4's active-window property, the `p9` library |

Four times a first result came from my own harness and not from the code under test. I found and corrected each before drawing a conclusion:

- A dotted-name test of shared-folders failed with `IndexError` in all three trees: upstream reads the last character of the policy file, and my test had created that file empty. With a header line, as the package ships, the test runs.
- The first real-`qfsd` race run stopped on upstream with a broken pipe (the server had exited between two renames). The driver now counts that as a failed attempt.
- In the VM test the first run refused every mount because a log file created by root was not writable for the service account.
- One `qrun` call timed out once on the Round-2 tree. Repeated 300 times per tree, upstream timed out once and Round 2 never (`logs/Rudd-O__ansible-qubes.r2-flake2.*.log`). With standard input closed, upstream's own client also returns without output in half of the runs or more, before and after the patch. Neither is a property of the patch.

## 4. Step 1: mechanical checks

All 12 pass. Log: `logs/step1-mechanical.log` (script: `step1.sh`).

- `sha256sum -c --strict patches/SHA256SUMS.txt`: 12 of 12 OK; 12 well-formed entries; the list matches the 12 patch files present.
- `git am --whitespace=error` on fresh `--no-hardlinks` clones of `community-repos/<slug>` at `HEAD`: 12 of 12 apply, one commit each, tree clean afterwards, `git diff --check` clean, no CR characters. No clone shares objects with its source (0 hard-linked files).
- `Author: faycalbaklouti <faycalbaklouti@users.noreply.github.com>` on all 12, and exactly one trailer, `Co-authored-by: sisyphus-dev-ai <sisyphus-dev-ai@users.noreply.github.com>`. No other trailers.
- **File modes: 0 changes in all 12 patches.** Checked three ways: `git diff --summary` is empty, old and new mode are equal for every one of the 58 changed files in `git diff --raw`, and no patch contains an `old mode`, `new mode`, `new file mode`, `deleted file mode` or `rename` line. All seven Round-1 flips are gone. No file is added, deleted or renamed.
- The tree produced from each exported patch equals the tree of the lane's own `fix/security-hardening` branch, and that branch sits one commit above upstream `HEAD`. The lane's 14 working trees are clean.
- Clone `HEAD` equals the SHA in `coverage.md` for all 14 repositories; tracked file counts match (1,869 in total).
- **Freshness:** `git ls-remote <url> HEAD` returned the audited SHA for all 14 repositories on 2026-12-09 (`logs/upstream-freshness.log`). The patches are against the current upstream tips.
- Syntax of every changed file with its own interpreter (`bash -n`, `sh -n`, `dash -n`, `perl -c`, Python compile, `node --check`; `.nft` files loaded with real `nft`): 58 files, 0 failures (`logs/syntax-sweep.r2.log`).
- The commit messages no longer contain any of the nine withdrawn claims.

## 5. Patch by patch

Each entry lists the Round-1 items, what was merged from the second reviewer ("Carbon"), what I saw, and anything new. Log names are relative to `logs/`.

### 5.1 `Rudd-O__qubes-shared-folders` — PASS, with one sentence to add to the summary

Logs: `Rudd-O__qubes-shared-folders.r2.log` (Round-1 harness), `.r2-qfsd.log` (real `qfsd`), `.r2-kernel-client.log` (VM), `.r2-dotted.log`, `.r2-cargo-resolve.log`, `qfsd-build.log`.

**Round-1 item: the race.** The script now enters the folder with `cd -P`, checks `/proc/self/cwd` against the authorized root and starts `qfsd 0 1 .`. The check and the export refer to the same directory, whatever happens to the path afterwards.

```
Round-1 harness (stand-in records the exported directory), 400 reconnects during the flip
[r1] exported inside root: 126, refused: 253, EXPORTED /srv/outside (escape): 21
[r2] exported inside root: 145, refused: 255, EXPORTED /srv/outside (escape): 0

Real qfsd, client attaches at once and reads a file, 400 reconnects during the flip
[pre] inside: 40, refused: 189, failed: 130, EXPORTED /srv/outside/deep (escape): 41 (outside file actually read: 41)
[r1 ] inside: 23, refused: 333, failed: 34,  EXPORTED /srv/outside/deep (escape): 10 (outside file actually read: 10)
[r2 ] inside: 89, refused: 311, failed: 0,   EXPORTED /srv/outside/deep (escape): 0  (outside file actually read: 0)
```

A deterministic version of the same attack (no racing): the client waits for the server's `ok`, renames an existing symlink over a parent directory through its first mount, then attaches.

```
[r1 ] second request attaches after the swap -> export root is /srv/outside/deep (OUTSIDE); read ../secret.txt -> 'OUTSIDE-SECRET'
[r2 ] second request attaches after the swap -> export root is shared/proj.real/deep (inside, the directory that was checked)
```

**Round-1 open item: the real `qfsd`.** Built from the tree's own `src/main.rs`, `Cargo.toml` and `Cargo.lock` against `p9` 0.3.3, offline, in the Fedora 41 container (`tests/shared-folders/build-qfsd.sh`). `p9`'s own 82 tests pass. Through the real server script, with a raw 9P2000.L client: version, attach, list, read, create, write, rename all work on `r2`; `..` from the export root stays at the root; the server exits with status 0 when the client disconnects.

Then the whole product with the **real Linux kernel 9p client** (kernel 7.0), in a throwaway VM: the real client program `qvm-mount-folder`, the real dom0 programs, the real server script and the real `qfsd`, joined by a stand-in for qrexec.

```
[pre] qfsd process -> cmdline: /usr/bin/qfsd 0 1 /srv/home/shared | cwd: /
[r2 ] qfsd process -> cmdline: /usr/bin/qfsd 0 1 .               | cwd: /srv/home/shared | uid: user
[r2 ] ls / read / create + write / mkdir + rename / chmod / unlink + rmdir / df / 8 MiB round trip / umount -> all rc=0, same as [pre]

mount of /srv/home/shared/link/private, where link -> /srv/outside
[pre] rc=0; MOUNTED; cat key.txt: OUTSIDE-PRIVATE-KEY ; a file written through the mount appears in /srv/outside/private
[r2 ] rc=126; NOT mounted | server: error: resolved folder /srv/outside/private escapes authorized root /srv/home/shared
```

This is the first before-and-after observation of the escape with the real client. It is still not a Qubes OS system: one VM plays client, dom0 and server.

**Merged from Carbon.** Qube names with a dot, `fullmatch`, and `--` before the qrexec target. Checked end to end: dom0 stores the grant for `web.app -> debian-12.1`, the real qrexec policy parser allows exactly that pair, the server query for `debian-12.1` succeeds and the same query from `debian-12X1` returns nothing. The two fixes do not interfere.

**What the real `qfsd` showed that Round 1 could not see.**

- **The client cannot create a symlink through a share.** `qfsd` answers `EACCES` to both requests that could make one, and `ln -s` through the kernel mount fails. The symlink that points outside must already exist in the shared folder (put there by the server's user, an unpacked archive, a git checkout and so on). The client *can* rename an existing symlink, which is what made the race usable.
- **Asking for the symlink itself gives nothing.** With `p9` 0.3.3, `qfsd` opens its root without following a final symlink, so upstream exports "a symlink object" and every read fails. Asking for a path *through* the symlink (`shared/link/private`) is what exports the outside directory, readable and writable. The summary's wording "can request a symlink pointing outside" should say "a path through a symlink".
- **In the swap case the client is not held inside the outside directory either.** `qfsd` notes the device and inode of its root when it starts, and opens the root again, by name, when the client attaches. A walk to `..` is stopped only at the directory it noted (read in the `p9` source, `src/server/mod.rs`). If the name points somewhere else at attach time, which is what the swap does on upstream and on the Round-1 patch, `..` is not stopped at all: the client read a file two levels above the export root (`../../top-marker.txt -> 'ABOVE-THE-SHARE'`), and `/etc/shadow` failed only on file permissions (`EACCES`). Without a swap (a plain request for a path through an existing symlink) `..` stops at the exported directory. Round 2 starts `qfsd` on `.`, which names the same directory both times, so the stop holds (`walk '..' -> lands on shared/proj.real/deep`).

**Still open after the patch (new finding, not a regression).** The authorized root is resolved with `realpath`, so it follows a symlink too. If the same client holds a second, wider grant, it can replace the authorized folder itself:

```
client holds two permanent grants: shared/ and shared/proj ; shared/stuff/oldlink -> /srv/outside exists
client renames proj -> proj.real and stuff/oldlink -> proj through the shared/ mount, then asks for shared/proj under the second grant
[pre] request shared/proj/private -> export root /srv/outside/private (OUTSIDE); read key.txt -> 'OUTSIDE-PRIVATE-KEY'
[r2 ] request shared/proj         -> export root /srv/outside (OUTSIDE);         read secret.txt -> 'OUTSIDE-SECRET'
[r2 ] the same request under the grant for shared/ -> REFUSED: resolved folder /srv/outside escapes authorized root /srv/home/shared
```

It needs an allow decision for an inner folder, write access to an outer folder through another grant (I tested two permanent grants to the same client), and an existing symlink. With a single grant I found no way around the check. I do not think this should block the patch: upstream is open in the same way and a real fix needs a design decision (for example refusing an authorized root that contains a symlink, which would also refuse folders the user deliberately shares through a symlink). But the summary and the commit message ("race-free symlink containment") must not be read as "symlink escapes are closed". Say in the summary that this case remains. The patch file does not have to change for this; if it is exported again for another reason, add the same sentence to the commit body.

**Other facts to state.** `p9` 0.3.3 does not exist on crates.io (latest: 0.3.2). The maintainer's RPM build makes it from 0.3.2 plus four patches kept in `Rudd-O/p9-fedora-packaging`; the lane's four fixture files are byte-identical to that repository and the crate checksum matches `Cargo.lock`. A plain `cargo build` of the upstream checkout cannot resolve the dependency (`failed to select a version for the requirement p9 = "^0.3.3"`, `logs/Rudd-O__qubes-shared-folders.r2-cargo-resolve.log`). Mixed versions still fail closed with the kernel client (`KV4`). Upstream's 7 unit tests pass on all trees.

### 5.2 `unman__shaker` — PASS

Logs: `unman__shaker.r2-mutt.log`, `.r2-extra.log`, `.r2-misc.log`, `.r2-git-policy.log`, `.r2-git-push-bypass.log`, `.r2-net.log`, `.r2-ghkey.log`.

**Round-1 items.**

- `setup_mutt.sh` uses upstream's `sed` logic again, with escaping, and hands the two password expressions to `sed` through a process substitution.

  ```
  [r1] rc=0 mode=600 | active settings: (none)      stderr: SyntaxError: unterminated string literal
  [r2] rc=0 mode=600 | active settings: set folder=imaps://imap.example.org:993/;set imap_user=alice;set imap_pass=imap-pass-1;...
  [pre] sed processes started: 5  ; with the IMAP password in argv: 1 ; with the SMTP password in argv: 1
  [r2 ] sed processes started: 16 ; with the IMAP password in argv: 0 ; with the SMTP password in argv: 0
  password p^a&s\s  [pre] sed: unknown option to `s' (password not set)   [r2] written verbatim
  ```

  The only difference from upstream's result file is a first line `##CONFIGURED`. Upstream meant to write it but never did (`[: !=: unary operator expected`), so upstream never asked "already configured?" on a second run; Round 2 does. Other fields and the PGP key ID with `^`, `&`, `\` are also written verbatim now.
- Dotted names and qrexec target spellings: `in.sh add web.app` works; `git-qrexec` reaches `debian-12.1` and `@default`; `-evil` is refused.
- The three mode flips are gone.

**Merged from Carbon.**

- Repository names with dots. Real `git clone` and `git push` of `project.git` and `my.dotted.repo` work on `r2`. Note for the summary: upstream refuses these names as well (its pattern has no dot), so this is new functionality, not a restored one. `..`, `.git`, `.hidden`, `a/b`, `-x` are refused.
- IPv4 octets from the NetVM above 255 are refused in both `in.sh` copies.
- The GitHub CLI key, see below.

**The policy bypass, now shown for writing too.** A client allowed only `qubes.Git+public-repo` names `secret-repo` in its request:

```
[pre] clone -> rc=0, got file: content-of-secret-repo | push -> rc=0 | secret-repo head changed on the server: YES
[r2 ] clone -> got file: <nothing>                    | secret-repo head changed on the server: no
```

**The GitHub CLI key (`7F38BBB59D064DBCB3D84D725612B36462313325`).** Round 1 asked for a refreshed key. Checked in the Fedora 41 container (`rpm` 4.20.1, rpm-sequoia 1.7.0):

- The Round-2 `gh.asc` (the same file in `qubes-builder/` and `qubes-doc/`) holds one key: primary `5612B36462313325`, created 2026-04-07, no expiry, user ID `GitHub CLI <opensource+cli@github.com>`, one subkey, two self-signatures, nothing else.
- GitHub's own keyring, fetched today from `cli.github.com/packages/githubcli-archive-keyring.asc`, holds the old key (expired 2026-09-05) and this new key. Exporting the new key from GitHub's keyring gives exactly the bytes of the Round-2 file (2,258 bytes, same SHA-256).
- The fixture `gh_2.106.1_linux_amd64.rpm` has the SHA-256 that GitHub's release API reports for the current release, and it is signed by key `5612b36462313325`.

  ```
  [pre] import: warning: Certificate 23F3D4EA75716059: The certificate is expired ... | rpmkeys --checksig rc=1 | key ID 62313325: NOKEY
  [r2 ] import rc=0                                                                 | rpmkeys --checksig rc=0 | key ID 62313325: OK
  ```

  One precision for the summary: the current package fails with the old file because GitHub signs with a new key (`NOKEY`); the old key being expired is the second reason, not the only one. Because the patch replaces a key block that nobody can review by eye, the advisory should print the fingerprint and the URL above so that the maintainer can compare.

**Unchanged from Round 1 and still true.** Namespace model: the three firewall files load on a first run without `dnat-dns` and nothing reaches the uplink for mullvad; for pihole and dnscrypt the redirect is lost when Qubes rebuilds `dnat-dns` and that fails closed. Text supplied by sys-net reaches only sys-net itself, also in `i2p/in.sh -p` (checked this round). A background reader gets 0 bytes of the script's standard input.

### 5.3 `nil0x42__qubes-screenshooter` — PASS

Log: `nil0x42__qubes-screenshooter.r2.log`.

**Round-1 items.** No `--` is passed to `qvm-move-to-vm` or `xclip` any more.

```
[r1] send-screenshot-to-active-vm vm=work -> exit 2 | NOT transferred | clipboard: no image
     log: qvm-run REAL-PARSER-ERROR exit=2 argv=['--no-gui', '--pass-io', '--service', '--', '--', 'qubes.Filecopy']
[r2] send-screenshot-to-active-vm vm=work        -> exit 0 | transferred (300x200, was 400x300) | clipboard: PNG matches
[r2] send-screenshot-to-active-vm vm=debian-12.1 -> exit 0 | transferred (300x200, was 400x300) | clipboard: PNG matches
[r2] send-screenshot-to-chosen-vm vm=debian-12.1 -> exit 0 | transferred (400x300, was 400x300) | clipboard: PNG matches
[pre] vm=work, no mogrify -> exit 0 | transferred (400x300, was 400x300)     <- sent uncropped
[r2 ] vm=work, no mogrify -> exit 2 | NOT transferred | mogrify crop failed
```

**Merged from Carbon.** `./` in front of every relative path, a check that the file exists, a remote path rooted at `${HOME:-/home/user}`, a 31-character limit, and a one- or two-value active-window property. All checked:

```
[pre] active window published with ONE value -> exit 255 | unable to get active window
[r2 ] active window published with ONE value -> exit 0 | transferred (300x200, was 400x300) | clipboard: PNG matches
[r2 ] arg='/tmp/shots/my shot (1).png' -> transferred | clipboard PNG matches     (pre: clipboard: no image, sh syntax error)
[r2 ] arg="/tmp/shots/it's $(touch pwn_r2).png" -> transferred | clipboard PNG matches ; no marker file anywhere
[r2 ] arg='-strip.png', '-shot.ppm', 'rel.png' -> transferred | clipboard PNG matches
[pre] a file that is not an image -> transferred as it is        [r2] -> exit 1 | NOT transferred
```

Notes: names of 32 or more characters, or not starting with a letter, are refused now (upstream passed anything on); that matches what Qubes allows. xfwm4 writes `[window, 0]` for a focused window (read in xfwm4's source), which both the old and the new pattern accept.

### 5.4 `Rudd-O__ansible-qubes` — PASS

Logs: `Rudd-O__ansible-qubes.r2.log`, `.r2-extra.log`, `.r2-flake.log`, `.r2-flake2.*.log`.

**Round-1 item: the hang.**

```
                                      r1                          r2
put_file -> /nonexistent-dir/x        HANG (killed after 25 s)    raised FileNotFoundError: [Errno 2] ... '/nonexistent-dir/x' (0.0s)
fetch_file <- /nonexistent-file       HANG                        raised FileNotFoundError (0.0s)
exec_command '/nonexistent/sh ...'    HANG                        raised FileNotFoundError (0.0s)
ansible ping, bad shell executable    HANG (killed after 40 s)    rc=2 with the error message
```

The same holds for non-ASCII paths (`/nonexistent-dir-é/ü`, `/nonexistent-файл`). More important for real playbooks: after an error the connection stays in step. On one connection I alternated failing and working calls; `r2` answered all seven correctly (including `IsADirectoryError` for a directory target), while upstream is out of step after its first error (`pass/fail from remote end is unexpected: b'17'`).

Everything else from Round 1 still holds: `make test` passes (11, 5, 3), real `ping`, `copy`, `fetch`, `command` work on `work` and `debian-12.1`, the hostile `stderr_len` is refused at once (controller peak 36 MiB against 336 MiB upstream), no `~/ansible-qubes.log`.

**Merged from Carbon.** UTF-8 byte lengths in the exception encoder (both ends ship together, so they agree), `flush` and `return` after an encoded exception, a list of `OSError` subclasses, `--` before the qrexec target, and `@default`, `@dispvm`, `@dispvm:NAME`, `uuid:` as targets. All accepted by the plugin, `qrun` and `bombshell-client`; `@dispvm:`, `@other`, `uuid:zz`, `work;id` are refused. The patch also edits upstream's test stand-in `tests/fakebin/qrexec-client-vm` so that it accepts `--`; the real `qrexec-client-vm` uses `getopt_long` and accepts it.

A side effect worth a line in the commit message: `qrun --proxy` now stages the client with `printf` instead of `echo`. Under `dash`, upstream's `echo` mangles the staged script (`SyntaxError: unterminated string literal`); `r2` runs.

### 5.5 `Rudd-O__git-remote-qubes` — PASS

Logs: `Rudd-O__git-remote-qubes.r2.log`, `.r2-extra.log`.

**Round-1 items.** The two reviewers proposed opposite repairs: Carbon wanted byte counts on both ends, I wanted the original character count kept. Round 2 keeps the character count, which is the only choice that works against an unpatched peer.

```
client=r1 server=r1 (répo.git) -> clone rc=124 (HANG: killed by timeout)
client=r2 server=r2 (répo.git) -> clone rc=0 push rc=0 fetch rc=0
client=pre server=r2 (répo.git) -> clone rc=0 push rc=0 fetch rc=0
client=r2 server=pre (répo.git) -> clone rc=0 push rc=0 fetch rc=0
```

Also checked in all four pairings: `café/répo.git`, a path with spaces, Japanese, an emoji, an apostrophe, and a path longer than 64 characters; and a server started in the `C`, `POSIX` and `C.UTF-8` locales. Dotted names, `@default` and `@dispvm:git-dvm` work; `-evil` is refused. The allow-list holds under `python -O` on both ends (`remote: bad command 'git-config'`), and a full clone, push and fetch works with `-O` on both ends.

**Merged from Carbon.** The two remaining `assert` statements in the client became real checks. A server that answers garbage makes the client stop with `local: wrong reply` and exit status 128.

Carbon's worry that the text-mode reader could swallow the first pack bytes did not show in any run, and the protocol explains why: after the `connect` line the client sends nothing until the server has answered.

### 5.6 `Rudd-O__qubes-pass` — NEEDS-CHANGE (minor)

Logs: `Rudd-O__qubes-pass.r2.log`, `.r2-extra.log`, `.r2-existing-entries.log`, `.r2-fixup.log`. Fixup: `fixups/Rudd-O__qubes-pass.r2-fixup.diff`.

**Round-1 items: all fixed.**

```
[r1] init 'Vault Key'            -> rc=2 store=MISSING | Invalid GPG key ID.
[r2] init 'Vault Key'            -> rc=0 store=created
[r2] init 'Jane Doe <jane@example.invalid>' 'Second Key <second@example.invalid>' -> rc=0 store=created (both IDs)
[r2] -d debian-12.1 / @default / $default / @dispvm:vault-dvm / uuid:... -> reach qrexec ; -d -evil -> rc=2
[r1] CLIP_TIME='abc; touch ...'  -> rc=0, REACHED_END, stderr 'die: command not found'
[r2] CLIP_TIME='abc; touch ...'  -> rc=1, stderr 'Error: Invalid PASSWORD_STORE_CLIP_TIME'
[r2] get web/broken              -> rc=2          (pre: rc=0)
[r2] init -- -p sub              -> rc=2
```

Normal use (insert, show, list, generate, multiline, mv, cp, rm, an entry with spaces, a non-ASCII entry) is the same as upstream. Modes are back to `100644`.

**The problem, from merging both reviewers' fixes.** Carbon found that the Round-1 `validate_entry` globbed against the service's working directory. Round 2 fixes that twice: it switches globbing off (`set -f`, `read -a`), and it also refuses every entry that contains a glob character or ends in a slash. The first fix is enough; the second refuses things that work upstream:

```
                                         pre                     r2                                    r2 + fixup
insert+get 'what?' / 'a[1]' / 'x*y'      rc=0 value=v            rc=2 Invalid password entry path.     rc=0 value=v
get 'web/'  (list a folder)              rc=0, listing           rc=2                                  rc=0, listing
mv web/site archive/  (move INTO a dir)  rc=0 moved=yes          rc=2 moved=no                         rc=0 moved=yes
get '*' with files in the service cwd    * is not in the store   Invalid password entry path.          * is not in the store (no globbing)
init '山田太郎' in the C locale            rc=0 store=created      rc=2 Invalid GPG key ID.              rc=0 store=created
```

`pass` itself accepts such names (for example `Gmail [work]`), and its manual documents the trailing slash for `mv` and `cp` ("it is always treated as a directory"). After the patch an existing entry of that kind can no longer be read, moved or removed through `qvm-pass`:

```
store created with the upstream service holds: Gmail [work].gpg  Other [x].gpg  plain.gpg  what?.gpg
[r2   ] existing entry 'Gmail [work]' -> show rc=2 value='' | mv rc=2 | Invalid password entry path.
[r2   ] rm of an entry with brackets  -> rc=2 ; file still in the store: yes
[r2fix] existing entry 'Gmail [work]' -> show rc=0 value='secret-of-Gmail [work]' | mv rc=0
[r2fix] rm of an entry with brackets  -> rc=0 ; file still in the store: no
```

The GPG ID case comes from a new "must contain a letter or digit" rule, which depends on the locale and protects nothing.

Why this is `NEEDS-CHANGE` and the other new refusals in this round are not: a refusal of input that worked upstream is acceptable when it protects something and is stated (Round 1 accepted dot-prefixed segments, leading dashes and `//` on that basis). These three protect nothing once globbing is off. It is the same kind of lock-out as the `qcrypt` key IDs in Round 1, and I rate it the same way.

**Fixup (3 lines in 2 files).** Remove the glob-character and trailing-slash tests from `validate_entry` and the letter-or-digit test from `validate_gpg_id`. Verified: every row above returns to upstream's behaviour, the literal `*` is passed to `pass` unexpanded, and all other rows of both test scripts are unchanged (control characters, leading dash, dot-prefixed segments, `..`, `//`, empty names and option injection are still refused).

If the parent session decides to keep the restrictions anyway, the summary's compatibility note must at least list them; today it mentions only dot-prefixed segments, leading dashes and `//`. Either way, "prevents CWD filename globbing in `validate_entry`" describes a defect of the Round-1 patch, not of upstream: upstream has no such function and passes `*` literally.

### 5.7 `codewhitesec__qubes-keepass` — PASS

Log: `codewhitesec__qubes-keepass.r2.log`.

```
[r1] dotted (debian-12.1)                 -> (qvm-run NOT invoked)
[r2] dotted (debian-12.1)                 -> cmd_args=['--trust-level', '4', '--', 'debian-12.1']
[pre] xfwm4-style active window (id, 0x0) -> (qvm-run NOT invoked)
[r2 ] xfwm4-style active window (id, 0x0) -> cmd_args=['--trust-level', '4', '--', 'work']
[r2 ] title=* _QUBES_VMNAME(STRING), xfwm4-style -> cmd_args=['--trust-level', '1', '--', 'untrusted']
[r2 ] perform_copy('debian-12.1') -> OK ; perform_copy('-evil' / '.hidden' / 'a b' / 'x\n') -> InternalError
```

The two-value fix came from Carbon and is correct: xfwm4 publishes `[window, 0]` for a focused window. One sentence for the summary: upstream's README assumes i3, where the property has one value, so "silently breaking the hotkey on Xfce" is better put as "adds Xfce support".

### 5.8 `ben-grande__qusal` — PASS, optional fixup attached

Logs: `ben-grande__qusal.r2-net.log`, `.r2-net-extra.log`, `.r2-wg-endpoint.log`, `.r2-awk-portability.log`, `.r2-misc.log`, `.r2-gpg.log`, `.r2-salt-gpg.log`, `.r2-extra.log`, `.r2-v6-*.log`.

**Round-1 items.** `qvm-copy-to-dom0 debian-12.1` and `qusal.BitcoinAuthGet` called by `btc.wallet` work. With no `DNS =` line the generated rules are `ip drop; ip6 drop` again, as upstream.

**Merged from Carbon.** A strict IPv4 and IPv6 check written in `awk`, inline comments stripped from `Endpoint`, and a literal (not regex) user match in `qusal.BitcoinAuthGet`. The last one corrects my own Round-1 fixup, which allowed the dot but kept the regex match.

```
qvm-wireguard, real awk on the qube's config file
[pre] 'Endpoint = [2001:db8::1]:51820'                           rc=2 'ip: parameter not set', no qvm-firewall call
[r1 ] 'Endpoint = [2001:db8::]:51820 # comment'                  rc=1 Invalid endpoint IP address
[r2 ] the same, and '[::1]:51820', '203.0.113.9:51820 # my provider', 'Endpoint=203.0.113.9:51820' -> add accept dsthost=... dstports=51820
[pre] '#Endpoint = 198.51.100.66:1' above the real line          -> add accept dsthost=198.51.100.66    <- opens the firewall to the commented-out address
[r2 ] the same                                                   -> add accept dsthost=203.0.113.9
[r2 ] '0.0.0.0/0:1-65535', '999.999.999.999:51820', '[2001::db8::1]:51820', port 0, port 65536, a host name -> rc=1, nothing passed to qvm-firewall

qusal.BitcoinAuthGet, password file holds btcXwallet:... and btc.wallet:...
[pre] caller 'btc.wallet' -> btcXwallet:WRONG-PASSWORD      <- the dot matched any character
[r2 ] caller 'btc.wallet' -> btc.wallet:RIGHT-PASSWORD
```

The namespace-model results of Round 1 are unchanged on `r2`: WireGuard DNS goes into the tunnel on a first run and after every rebuild of `dnat-dns`, and in no state, patched or not, does a packet reach the uplink. The signature quorum, the Electrum check, the Pi-hole file and the Salt compile behave as in Round 1.

**New: the address check needs `gawk`.** It uses `{1,3}`-style repetition. Debian 12's `mawk` (1.3.4-20200120) does not support that and rejects nine of the ten valid test addresses (all but the bare `::`):

```
is_valid_ip, 29 test values (4 = IPv4, 6 = IPv6, - = rejected)
[r2] awk=gawk        4444--------666666-----------
[r2] awk=mawk        ---------------6-------------
[r2] awk=busybox awk 4444--------666666-----------
[r2 awk=mawk] 'DNS = 10.2.0.1' -> rules written: ip drop; ip6 drop -> into the tunnel: DNS:0 TCP80:0     (nothing leaks, but nothing works)
```

This does not hit a stock Qubes system: `qubes-core-agent` depends on `gawk` (Debian `Depends`, Fedora `Requires`, upstream `main` and `release4.3`), and Debian gives `gawk` priority over `mawk`, so `awk` is `gawk` in every Qubes template, and dom0 is Fedora. It would hit a qube whose administrator switched `awk` to `mawk`. `fixups/ben-grande__qusal.r2-optional-awk-portability.diff` (10 lines in 2 files) rewrites the patterns without repetition counts: identical verdicts under all three implementations, identical endpoint results, DNS flows under `mawk`. Optional.

**Behaviour to state in the summary.** If the only `DNS =` value is invalid (`999.999.999.999`, `010.2.0.1`), Round 2 treats it as "no DNS server" and blocks all forwarding; upstream broke only DNS in that case. The commit message says so, the summary does not. With several `[Peer]` sections only the first `Endpoint` is allowed through the qube's firewall (upstream mixed the first address with the last port). Host names as endpoints and `my_host` in `qusal.ConnectTCP` are refused, as in Round 1.

### 5.9 `raffaeleflorio__qubes-url-redirector` — PASS

Logs: `raffaeleflorio__qubes-url-redirector.r2.log`, `.r2-extra.log`.

```
[r1] stored {"default_action":1,"default_vm":"debian-12.1"} -> active {"default_action":3,"default_vm":null} | written back the same
[r2] stored {"default_action":1,"default_vm":"debian-12.1"} -> active and written back unchanged
[r2] helper: debian-12.1, @dispvm:deb-12.1-dvm, $default, @default, $dispvm, a.b.c -> forwarded to qubes.OpenURL
[r2] helper: "work\n", -x, @dispvm:, @other, 'a b', .hidden, 'work;id', file:///etc/passwd, --view-only=http://x -> rc=1
[r2] https://www.google.com/url?q=https://evil.example/ -> {"cancel":true} +sent-to-other-VM      (pre: {"redirectUrl":null})
```

Note: a `uuid:` target is refused (upstream forwarded anything). The summary's general sentence about "full support for ... `uuid:...`" does not hold for this patch; the patch's own row lists the accepted forms correctly.

### 5.10 `kushaldas__qubes_ansible` — PASS

Log: `kushaldas__qubes_ansible.r2.log`.

```
[r1] ping debian-12.1 -> rc=2 | ValueError: Invalid Qubes VM name: 'debian-12.1'
[r2] ping debian-12.1 -> rc=0 | debian-12.1 | SUCCESS
[r1] exec_command on host 'work\n' -> returned (2, b'')         [r2] -> raised ValueError: Invalid Qubes VM name: 'work\n'
[pre] put_file -> /nonexistent-dir/x -> returned None ; file content executed as shell commands in the VM: YES
[r2 ] put_file -> /nonexistent-dir/x -> raised RuntimeError   ; file content executed as shell commands in the VM: no
```

`ping`, `copy`, `fetch`, `-u root` and pipelining pass with real `ansible-core` 2.18.20.

### 5.11 `unman__qubes-sync` — PASS

Log: `unman__qubes-sync.r2.log`. The tree is identical to my Round-1 fixed tree. Real `rsync` 3.5.0 daemon as root with the shipped chroot:

```
[r1] rel_link -> /rsyncd-munged/doc.txt ; server-side: No such file or directory
[r2] rel_link -> doc.txt                ; server-side: hello
[r2] listening on 127.0.0.1:873 only ; uploads owned by user:user ; write through dir_link: escaped=no ; read through abs_link: leaked=0
```

### 5.12 `3hhh__qcrypt` — PASS

Log: `3hhh__qcrypt.r2.log`. The tree is identical to my Round-1 fixed tree.

```
[r1] ^[0-9a-zA-Z][0-9a-zA-Z_+.-]*$    '_backup'=NO '+plus'=NO
[r2] ^[0-9a-zA-Z_+][0-9a-zA-Z_+.-]*$  '_backup'=ok '+plus'=ok '..'=NO '.hidden'=NO '-opt'=NO '--key-file'=NO
key-file backup, the tree's own copy and chmod lines under umask 022:   [pre] backup mode 666   [r2] backup mode 600
```

Upstream's shellcheck gate is clean; a mount point with a space is unmounted; a failing close still ends in exit status 1 on all three trees, which is why claim 9 was withdrawn.

## 6. `SUMMARY.md` and `coverage.md`

### 6.1 The 9 withdrawals: all done

Each is listed under "Withdrawn Round-1 Sub-Claims", is absent from the ranked table, and is absent from the commit message of its patch.

| # | Withdrawn sub-claim | Listed as withdrawn | Gone from the ranked table and the commit message |
|---|---|---|---|
| 1 | shaker: `git-qrexec` "background stdin-racing logger" | yes (1) | yes |
| 2 | shaker: `in.sh` injection into "higher-trust NetVMs/firewalls" and `rc.local` | yes (2) | yes; only the dom0 working-directory glob remains, which is what I measured |
| 3 | git-remote-qubes: `quotedlen` "characters instead of UTF-8 bytes" | yes (3) | yes; the patch keeps the character count |
| 4 | git-remote-qubes: "`..` path traversal" | yes (4) | yes |
| 5 | shared-folders: "`DENY_ALWAYS` bypass" | yes (5) | yes; the check stays as defence in depth |
| 6 | url-redirector: helper "transfers local files" | yes (6) | yes |
| 7 | qusal: inline-commented `DNS =` gives broken nft | yes (7) | yes |
| 8 | qubes-sync: symlinks "targeting arbitrary server paths" | yes (8) | yes; `munge symlinks` is dropped |
| 9 | qcrypt: `qcrypt close` reports success while layers stay mounted | yes (9) | yes |

One leftover outside the summary: the lane's test suite still counts tests for withdrawn claims among its "fails on upstream" results (for example `test_closeC_propagates_cleanClose_failure`, `test_query_rejects_deny_always_decision`). They are fine as regression tests of the patch's behaviour, but a failing test of that kind is not evidence of a vulnerability.

### 6.2 The 16 other corrections: 15 done, 1 partly done

| # | Correction asked in Round 1 | Round-2 text | Status |
|---|---|---|---|
| 10 | screenshooter: not "shell command injection" | "Fail-closed privacy fix & filename robustness ... no security impact demonstrated on dom0-generated paths" | done |
| 11 | keepass: not "spoofing" | "broke on crafted guest window titles and expanded `*` against dom0 CWD filenames" | done |
| 12 | keepass: trust-level wrap-around is not attacker-reachable | "not reachable from dom0, where qubes-guid sets labels 1..8" | done |
| 13 | kushaldas: rank 2 and "root shell injection" overstate | now rank 7, LOW; "operator-supplied"; "no dom0 execution demonstrated" | done |
| 14 | shaker: `enX0` does not apply to Qubes templates | "NOT a leak on Qubes OS templates ... rule hygiene" | done |
| 15 | qusal: "DNS fail-open" should be "DNS outage" | "suffered DNS outages ... (0 leaked packets)" | done |
| 16 | qusal: Pi-hole keyring is a broken check, not an exploit | listed under "Hardening & functional fixes" | done |
| 17 | qusal: the policy typo matters only with a later broader rule | listed under "Hardening & functional fixes", no impact claimed | done |
| 18 | qubes-sync: blocked by the stock input firewall | "Defense-in-depth hardening ... qubes-ipv4.nft already blocks" | done |
| 19 | git-remote-qubes: needs `python -O` | "Conditional on python -O / PYTHONOPTIMIZE (not default Python)" | done |
| 20 | ansible-qubes: the log holds transport-level command lines | "transport-level command lines" | done |
| 21 | shared-folders: proven only to "server started on the outside directory" | "causing ruddo.ConnectToFolder to start qfsd exporting the outside directory" | done; two precisions in 6.4 |
| 22 | url-redirector: "bypassing the whitelist completely", "`javascript:` injection" too strong | "skipping the extension's whitelist check for that request (subsequent hops are filtered again)" | done |
| 23 | qubes-pass, qcrypt: drop no-effect items; "key file", not "master key" | `$f`, `communicate("")` and the traversal item are gone; "keyfile backups" | done |
| 24 | "Every finding was proven with pre-fix FAIL -> post-fix PASS ... live tool verification" is not accurate | the sentence is gone and an evidence table was added, but see 6.4, items 1 to 3 | **partly** |
| 25 | "All 12 patches were verified" | true for 11; qubes-pass needs the 3-line fixup | done, except that one patch |

### 6.3 Placement: agreed

- `01-in-qubes-threat-model-qsb`: 0. None of these projects is part of Qubes OS or installed by default. Nothing here should be sent to the Qubes security team.
- `02-outside-threat-model-worth-fixing`: all 12.
- `03-community-vpn-guides-leaks`: cross-reference only, namespace model only, for shaker `mullvad` and for the Pi-hole and dnscrypt files of shaker and qusal. qusal `sys-wireguard` is correctly excluded (0 packets on the uplink in every state, again in this round), and so is `enX0`. The summary says plainly that no live `tcpdump` capture exists.

### 6.4 What `SUMMARY.md` still needs before publication

1. **The test counts are wrong.** The summary says "61 failed assertions across 12 repos" on upstream and "67 / 67 passed" after. The lane's own logs show 64 tests: on upstream 58 fail and 6 pass, after the patch 64 pass. (The 6 that pass on upstream are sanity checks such as upstream's own unit tests.) The separate real-binary suite has 12 tests and only a post-fix log. Also, `tests/test_ruddo_ansible_qubes.py` was edited at 09:56 UTC, five minutes after its logs were written (09:51); the six test names are the same, but those two logs were not regenerated from the file as it is now.
2. **The evidence table lists runs that are not in the lane's `tests/` and `logs/`.** It presents the four tiers as evidence "across `tests/` and `logs/`". These runs are not there. They exist, with the results the summary quotes, only in the reviewers' workspaces (Round 1: `verify-fable-c3/`; now also `verify-fable-c3-r2/`):
   - Tier A: real `ansible-core` runs (the lane's tests install stub `ansible` modules); Salt 3007 `state.show_sls`; the 5-key quorum and inline-signature tests (the lane has one real-`gpg` test, with a single key); real `cryptsetup`, `findmnt` and `umount` (the lane uses stand-ins for the last two and never runs the first); every memory figure.
   - Tier B: the probe packets. The lane's tests check the `nft` files with `nft -c` and, in the suite that has a post-fix log only, load them twice in a private network namespace. They send no DNS or TCP probe through them. Their only connection test is the rsync loopback check.
   - Tier C: the real `qvm-open-in-vm` (the lane records the arguments given to `sudo`), the real `qvm-run` argument parser (the lane uses hand-written stand-ins) and the qrexec policy parser.

   To be fair to the lane, its tests do run these real tools: the compiled `qfsd` (one smoke test), `git` push and clone on a UTF-8 path, `rpm --import` with `rpmkeys --checksig`, the `rsync` daemon, `gpg`, `shellcheck` and Node; and, in the suite that has a post-fix log only, `pass`, Xvfb with `xprop`, `xwininfo`, `xclip` and `mogrify`, and the dom0 `qvm-copy-to-vm` script. For the rest, point the table at the reviewers' logs or ship those scripts and logs with the publication.
3. **The "How It Was Proven (pre-fix FAIL -> post-fix PASS)" column: in 9 of the 12 rows, part of what the cell describes is not in the two logs it links to.** The links go to the per-repository suites. The lane's real-tool suite (`test_adversarial_round2.py`) has a post-fix log only, so nothing in it is a before-and-after observation. The table after this list gives the split row by row. Two more points: the real-`qfsd` smoke test "fails on upstream" because the test feeds a two-line dom0 reply to upstream's one-line script, not because of the escape; and "13/400 escapes in Round 1" in row 1 is my Round-1 measurement of the Round-1 patch, which the linked upstream log cannot contain. Real before-and-after traces for every row are in this workspace (listed at the end of section 10). Link those, or reword each cell to what its two logs contain.
4. **Row 1, shared-folders.** Say "a path through a symlink" (asking for the symlink itself exports nothing with `p9` 0.3.3). Say that the symlink must already exist: the client cannot create one through the share. Add the open case: two overlapping grants (5.1). The note already says that `Cargo.lock` lists `p9` 0.3.2 while `Cargo.toml` asks for 0.3.3; add that 0.3.3 is not on crates.io and is 0.3.2 plus the maintainer's four packaging patches, so that a reader can rebuild `qfsd`. "racing a directory-to-symlink swap" describes the Round-1 patch, not upstream, which has no check to race. Optional: on upstream, a swap between the server's start and the client's attach also lets the client walk above the exported directory (5.1). If the row mentions it, it must give the tier: real `qfsd`, raw 9P client, stand-in for qrexec.
5. **Row 10, qubes-pass.** Either apply the fixup, or extend the compatibility note with entry names containing `*`, `?`, `[` or a control character, a trailing `/`, and GPG IDs without ASCII letters or digits. Drop or reword "prevents CWD filename globbing": upstream does not glob; the Round-1 patch did.
6. **Row 2, shaker.** The current `gh` RPM fails with the old key file because it is signed by a newer key; expiry is the second reason. `project.git`-style names are new functionality. Print the key fingerprint and its source URL.
7. **Row 3, qusal.** State that an invalid-only `DNS =` value now blocks all forwarding, and that the address check relies on `gawk`.
8. **Row 11, keepass.** Upstream's README assumes i3; "adds Xfce support" is the accurate wording.
9. **Row 8, url-redirector.** For `url=data:...` upstream returned a redirect to the `data:` URL, not `null`. Both skip the whitelist check; the example is in the wrong half of the sentence.
10. **Top of the file.** "Full support for ... `uuid:...`" is not true of every patch: url-redirector refuses `uuid:` targets, and the tools that take a plain qube name (screenshooter, keepass, kushaldas, shared-folders) accept names only. Write "where the tool takes a qrexec target".
11. **The lane's tests cannot be run by a reader as they are.** The real-tool suite hard-codes this host's paths: the second reviewer's Round-1 workspace (`verify-carbon-c3/pkgroot`) for its binaries, `/srv/qubes-lab/repos` for the Qubes scripts, and the lane directory itself. The `qfsd` smoke test takes the `p9` 0.3.2 source from `/home/ubuntu/.cargo/registry`. Several tests need password-less `sudo`. If these files are published as the verification steps, state the prerequisites and make the paths relative.

**Table for item 3: where each run described in the "How It Was Proven" column actually is.**

| Row | In the two linked logs (before and after) | Only in the lane's post-fix-only suite | Only in the reviewers' workspaces |
|---|---|---|---|
| 1 shared-folders | dom0 Python and server script; real `qfsd` smoke test (see item 3); 400-reconnect race with a `qfsd` stand-in; dotted names | dotted names again | the "13/400" figure |
| 2 shaker | real `rpm --import` and `rpmkeys --checksig`; `setup_mutt.sh` run; `nft` files checked with `nft -c` | `git-qrexec` with dotted names, against stand-ins; `nft` files loaded twice | real `git` clone and push through `git-qrexec`; probe packets |
| 3 qusal | real `gpg` with one key; `qvm-wireguard` endpoint cases; `nft` files checked with `nft -c` | more endpoint cases; generated rules loaded twice | 5-key quorum and inline signatures; Salt `state.show_sls`; probe packets |
| 4 ansible-qubes | `FileNotFoundError` round trip; upstream's three probe scripts; the `stderr_len` check against stub `ansible` modules | `@dispvm:NAME` target | real `ansible-core` runs; the memory figures |
| 5 git-remote-qubes | real `git` push and clone on a UTF-8 path; the `python3 -O` check with a `git` stand-in | the same again | fetch; the pairings of upstream and patched ends |
| 6 qcrypt | all four items (the unmount test with stand-ins for `findmnt` and `umount`) | `shellcheck` again | nothing |
| 7 kushaldas | the failed-redirect test under `bash`, with a `qvm-run` stand-in and stub `ansible` modules | dotted names | real `ansible-core` runs; `dash` |
| 8 url-redirector | Node harness; helper frames into a recorder that stands in for `sudo` | dotted names | the real `qvm-open-in-vm` |
| 9 screenshooter | recorders in place of every tool | real Xvfb, `xprop`, `xwininfo`, `mogrify`, `xclip`, dom0 `qvm-copy-to-vm` | the same with the real `qvm-run` parser, before and after |
| 10 qubes-pass | a `pass` stand-in | real `pass` and `gpg` | real `pass` and `gpg`, before and after |
| 11 keepass | an `xprop` stand-in; the config unit tests | real Xvfb and `xprop` | real Xvfb and `xprop`, before and after |
| 12 qubes-sync | everything (real `rsync` daemon) | the same again | nothing |

### 6.5 `coverage.md`

Accurate: SHAs, file counts (1,869), verdict and folder columns, and the note that qusal's `salt/dotfiles` submodule is not part of the audited files. All 14 SHAs are still the upstream tips. I did not check the star counts.

## 7. Fixups from this round

In `fixups/`, with `SHA256SUMS.txt` (self-check passes). Both apply to the Round-2 tree with `git apply --check --whitespace=error` and change no file mode.

| File | Needed? | What it does | Size | How it was tested |
|---|---|---|---|---|
| `Rudd-O__qubes-pass.r2-fixup.diff` | yes, for a `PASS` | removes the three unneeded refusals (5.6) | 2 files, +3 -3 | both qubes-pass test scripts on `r2` and `r2fix`, in the `C` and `C.UTF-8` locales: only the rows in 5.6 change (`Rudd-O__qubes-pass.r2-fixup.log`) |
| `ben-grande__qusal.r2-optional-awk-portability.diff` | optional | the address check without `{n,m}` repetition (5.8) | 2 files, +10 -10 | 29 values under `gawk`, `mawk`, busybox `awk`; 19 endpoint cases; namespace model under `mawk` |

No fixup for the open shared-folders case: closing it is a design choice for the maintainer.

## 8. What I did not verify

- **No live Qubes OS test.** dom0 and the lab VM were not touched, and the lab's package freshness was not checked. Under the repository's claim bar every item can be published only as a verifiable fact with its steps and its tier, marked "no security impact demonstrated" where section 5 of either review says so.
- **The kernel-client test is one VM.** Client, dom0 and server share a guest and the qrexec hop is a stand-in. The kernel is the lab host's kernel (7.0), not a Qubes template kernel.
- **The swap after the server's `ok`, the walk above the export root, and the two-grant case** were shown with the raw 9P client only, not with the kernel client.
- **No real browser** for the URL redirector; Salt compile (`state.show_sls`) only; `dnf install gh` was not run (only `rpm --import` and `rpmkeys --checksig`); boot ordering of the firewall services is from source reading; xfwm4's property is from its source, not from a running xfwm4.
- **I did not re-run the lane's own test suites.** They run parts as root on the shared host. I read them and their logs, and confirmed that each lane branch equals its exported patch.
- **The two `CLEAN` repositories** have no patch and were not re-audited. Their upstream `HEAD` is unchanged, so my Round-1 statement stands as it was (spot check, not a full audit).
- **Timing-sensitive tests** (the 400-reconnect races) ran on a shared, busy host. The counts vary from run to run; the zero for `r2` follows from how the script works, not from the count alone.
- **This is one reviewer.** The second reviewer's Round-2 review (`verify-carbon-c3-r2/review.md`) approves 12 of 12. I read it only after my own verdicts were written. It reports none of the three new items of section 1. On qubes-pass the two reviews differ for a simple reason: its test lists the refusal of `*` as the expected result and has no case with an entry that already exists under such a name. `tests/qubes-pass/existing-entries.sh` reproduces the difference in one run.

## 9. Operational notes for the parent session

- **`AGENTS.md` is still stale** about the lab host's address and size. I confirmed again that the host is not the forbidden instance. This file contains no address and no instance ID.
- **One SSH connection attempt timed out** early in the session; the command had not started and I ran it again.
- **The lane's tests run as root on the shared host.** Several call `sudo -n unshare -n ...` to load `nft` files and to start an `rsync` daemon, and two call `sudo nft -c -f` in the host's own network namespace. What they run is harmless (a private network namespace, temporary directories; `nft -c` only checks and changes nothing), but it is the same pattern that caused the near miss reported in Round 1. A container would be safer.
- **The second reviewer's Round-2 tests use my Round-1 workspace.** `verify-carbon-c3-r2/tests/verify_git_and_ansible.py` and `verify_qusal.sh` import ansible-core and Salt from `verify-fable-c3/scratch/pylib-ansible` and `pylib-salt` with the host's Python 3.12. That wrote 806 `__pycache__` files there between 10:14 and 10:22 UTC (333 and 473). No source file changed and no result of mine is affected: my containers mount that directory read-only and use Python 3.11 and 3.13. It does mean that the two Round-2 reviews share those two libraries, and that those two scripts ran directly on the host (as the unprivileged user), not in a container.
- **My only privileged action** was reading the host's kernel image (`sudo cat`) to boot the throwaway VM. The copy is deleted. I loaded no kernel module and mounted nothing on the host.
- **Clean-up.** No Cargo `target/` directory remains (0 in my workspace, 0 in the lane directory); the build tree and the VM image are deleted; no container of mine is running; I created no container image (I reused the two from Round 1).
- I wrote only under `verify-fable-c3-r2/`. `community-repos/`, `repos/`, `tracker/`, dom0 and both lane directories were read, never written; all clones are `--no-hardlinks`.

## 10. Where things are

| Path under `verify-fable-c3-r2/` | Content |
|---|---|
| `review.md` | this report |
| `fixups/` | the two diffs of section 7 and `SHA256SUMS.txt` |
| `logs/README.md` | what the labels mean, and four known harness properties |
| `logs/step1-mechanical.log`, `logs/upstream-freshness.log`, `logs/syntax-sweep.r2.log` | section 4 |
| `logs/<slug>.r2.log` | the Round-1 tests, re-run on `pre`, `r1`, `r2` |
| `logs/<slug>.r2-*.log` | tests added in this round |
| `logs/Rudd-O__qubes-shared-folders.r2-qfsd.log`, `.r2-kernel-client.log` | real `qfsd`; real kernel client |
| `logs/unman__shaker.r2-ghkey.log` | the GitHub CLI key (`tests/shaker/ghkey/run.sh` reproduces it from the keyring files stored next to it) |
| `tests/` | every script (`tests/net/run-in-lab.sh` runs one in a container; `tests/shared-folders/kvm/` builds and boots the VM; `tests/shared-folders/build-qfsd.sh` builds `qfsd`) |
| `tests/r1-orig/` | the Round-1 scripts as they were, for comparison |
| `interdiff/<slug>.fix-vs-r2.diff` | my Round-1 fixed tree against the Round-2 tree |
| `interdiff/<slug>.upstream-vs-r2.diff` | upstream against the Round-2 tree |
| `clones/<slug>.{pre,r1,r2}` | the three trees per repository (`.r2fix` for the two fixups) |
| `work/bin/qfsd` | the `qfsd` binary used in the tests (SHA-256 `5709ae76...`, see `logs/qfsd-build.log`) |
| `work/p9/` | what the binary was built from: the `p9` 0.3.2 crate, the maintainer's packaging repository, and the patched 0.3.3 source |
| `step1.sh` | the script behind section 4 |

Real before-and-after traces for the ranked table of `SUMMARY.md`, by row: 1 `Rudd-O__qubes-shared-folders.r2-qfsd.log` and `.r2-kernel-client.log`; 2 `unman__shaker.r2-git-push-bypass.log`, `.r2-mutt.log`, `.r2-net.log`, `.r2-ghkey.log`; 3 `ben-grande__qusal.r2-salt-gpg.log`, `.r2-extra.log`, `.r2-net.log`, `.r2-wg-endpoint.log`; 4 `Rudd-O__ansible-qubes.r2.log`; 5 `Rudd-O__git-remote-qubes.r2.log`; 6 `3hhh__qcrypt.r2.log`; 7 `kushaldas__qubes_ansible.r2.log`; 8 `raffaeleflorio__qubes-url-redirector.r2.log`; 9 `nil0x42__qubes-screenshooter.r2.log`; 10 `Rudd-O__qubes-pass.r2.log`; 11 `codewhitesec__qubes-keepass.r2.log`; 12 `unman__qubes-sync.r2.log`.
