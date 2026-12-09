# Round-2 review — lane C1 unified patch set (8 patches)

Reviewer: `anthropic/claude-fable-5-2`, 2026-12-09. Workspace: `/srv/qubes-lab/runs/expansion-20261209/verify-fable-c1-r2/`.
Reviewed: `lane-c1-round2/` (8 patches, `SUMMARY.md`, `coverage.md`), checked against every item of my Round-1 review (`verify-fable-c1/review.md`).
Nothing in `community-repos/`, `repos/`, `tracker/`, `lane-c1-round2/` or dom0 was modified. dom0 was never contacted, so nothing here is a live-Qubes result. This is the Fable half only; no second model took part in this review.

## Verdicts (8 of 8 patches)

Six patches are accepted. Two need the same small change (an 11-line fixup, tested here). 0 QSBs.

| # | Patch | Round 1 | Round 2 | Main reason | Fixup from this review |
|---|---|---|---|---|---|
| 1 | `tasket__wyng-backup.patch` | NEEDS-CHANGE | **ACCEPT** (four limits to add to the text) | All five Round-1 problems are fixed and both attack variants stay blocked. Four situations where the protection does not apply are missing from "Known Limits". | optional: `fixups/tasket__wyng-backup.optional-same-dest.diff` |
| 2 | `tasket__wyng-backup-09alpha.patch` | NEEDS-CHANGE | **ACCEPT** (same four limits) | Same result as #1 on the dev branch. Still one large commit. | optional: `fixups/tasket__wyng-backup-09alpha.optional-same-dest.diff` |
| 3 | `tasket__wyng-util-qubes.patch` | NEEDS-CHANGE | **NEEDS-CHANGE** (new problem) | Round-1 problems are fixed. The new XML check can make an honest backup impossible to list, verify or restore. | required: `fixups/tasket__wyng-util-qubes.r2-fixup.diff` |
| 4 | `tasket__wyng-util-qubes-10alpha.patch` | ACCEPT WITH CAVEATS | **NEEDS-CHANGE** | Same XML check, same lock-out. The file is unchanged since Round 1; my Round-1 acceptance missed this. | required: `fixups/tasket__wyng-util-qubes-10alpha.r2-fixup.diff` |
| 5 | `Qubes-Community__Contents.patch` | NEEDS-CHANGE | **ACCEPT** | `mount_lvm_image.sh` now follows the Qubes rules for attach and remove; kill switch gives 0 cleartext packets with IPv6 on and off. Still needs one run on a real dom0 (the summary says so). | none |
| 6 | `freedomofpress__securedrop-client.patch` | NEEDS-CHANGE | **ACCEPT** | All upstream suites pass; extracted directories are 0700 on Python 3.12 and on Debian 12's Python 3.11. | none |
| 7 | `maqp__tfc.patch` | NEEDS-CHANGE | **ACCEPT** | Tree is byte-for-byte the Round-1 patch plus my fixup. Long outages recover; the huge-number crash and lock-out stay fixed, now shown for both dispatchers. | none |
| 8 | `freedomofpress__securedrop-workstation.patch` | ACCEPT as hardening | **ACCEPT as hardening** | File unchanged (`cmp -s`). Upstream local suite gives the same result on stock and patched. | none |

Nothing here meets the bar for contacting the Qubes security team. None of these projects ships in a default Qubes OS installation.

Before publishing, in this order:

1. Apply the two required fixups to patches 3 and 4 (or take the DOCTYPE check out of them).
2. Add limits L4 to L7 of section 2.3 to "Known Limits" (L5 can instead be closed with the optional fixups).
3. Narrow the sentence about the restore tag (section 3.5).
4. Fix the smaller points listed in section 8.

### The one new problem, in plain words (patches 3 and 4)

With the patched `wyng-util-qubes`, a normal backup can succeed and then the same tool refuses to list, verify or restore it. It happens when `/var/lib/qubes` holds any `.xml` file that is not well-formed XML, or that has a `DOCTYPE`, even if the tool never uses that file. Qubes itself puts such files there: at every dom0 start it runs `cp /var/lib/qubes/qubes.xml /var/lib/qubes/backup/qubes-<date>.xml` (qubes-core-admin `release4.3`, `linux/aux-tools/startup-misc.sh` line 11), I found nothing in qubes-core-admin that ever removes these copies, and the tool backs up every `*.xml` under `/var/lib/qubes`. That `cp` is not atomic, so one boot with a full disk or a power cut at that moment can leave an empty or cut-off copy, and from then on every backup session is affected. I did not reproduce the interrupted `cp` on a real dom0; the tests place such a file by hand and then use the real tools. Stock restores such backups without complaint. Details and the fix are in section 3.

## 0. Round-1 items: fixed or not

| Round-1 item | Round-2 result | Evidence (this workspace) |
|---|---|---|
| Wyng W1: two encrypted drives used in turn at one URL were refused | fixed on `main` and `09alpha` | `logs/wyng-s30-regress-{r2,09alpha-r2}.log` (5 probes rc 0 each) |
| Wyng W2: archive deleted and created again at the same URL was unusable | fixed | same logs (R2, R3 probes) |
| Wyng W3: deliberate encrypted to unencrypted re-creation had no way forward | fixed when done with the patched `arch-init`; **not** for the same history made under unpatched Wyng (limit L7 below) | `logs/wyng-s50-edges-*.log`, `logs/wyng-s53-upgrade-stale-r2.log` |
| Wyng W4: truncated local cache gave a permanent error | fixed for every kind of damage to the cached `archive.ini`; the price is limit L4 below | `logs/wyng-s51-damaged-cache-*.log` |
| Wyng G1: an archive that was only read was not protected | fixed, checked for first contact by `list`, `verify`, `receive` and `arch-check` | `logs/wyng-s60-*`, `logs/wyng-s61-readonly-matrix-*.log` |
| 09alpha: other drives' cache directory deleted at `arch-init` | fixed: rollback of drive A is still noticed after drive B was created | `logs/wyng-s52-misc-09alpha-r2.log` (M4) |
| 09alpha: one commit mixing security fixes and alpha repairs | not split (532 insertions, 225 deletions; was 562 and 239). The summary now says upstream may want it split. `misc/convert-dir-to-subvol.sh` is no longer touched. | `logs/01-mechanical.log` |
| wyng-util-qubes: `--passcmd` after `--` broke `verify`, `prune`, `delete` for API callers | fixed: option is at position 1, before the action and before `--`; all three really work | `logs/21-wuq-argv-probe.log`, `logs/wuq-q20-api-*.log` |
| wyng-util-qubes: `backup-restore-in-progress` removed after a failed restore | fixed for a failed settings step; see 3.5 for what it does not cover | `logs/wuq-q50-*`, `logs/wuq-q51-*` |
| wyng-util-qubes: XML entities with old lxml | check added and it holds, but it causes the lock-out above | `logs/wuq-q60-*`, `logs/wuq-q61-*` |
| TFC: after an outage of more than 5000 packets everything was dropped | fixed (my Round-1 fixup, unchanged) | `logs/40-tfc.log` |
| TFC: lane test could exhaust host memory | fixed: the test file sets a 2 GiB address-space limit itself | `tests/lane-r2/test_maqp_tfc.py` lines 1–9 |
| Contents: `mount_lvm_image.sh` attached to a halted qube and removed a running one | fixed | `logs/50-contents-scripts-model.log`, `logs/51-contents-real-parsers.log` |
| Contents: `ip6 qubes` lines printed errors with IPv6 off | fixed (guarded by `nft list table ip6 qubes`): 0 output lines | `logs/52-contents-vpn-killswitch-netns.log` |
| securedrop-client: `log/tests` regression | fixed: 21 passed | `logs/70-sdc-upstream-r2.log` |
| securedrop-client (found by Carbon): leaf directories not 0700 under Python 3.12, absolute in-destination names extracted to the wrong place | fixed, and I reproduced both on the Round-1 tree | `logs/71-sdc-extract-modes.log` |
| 10alpha summary: `Set changed size during iteration` | withdrawn in `SUMMARY.md` rank 4 | — |
| Wording: "live" used for stubbed tests, "dom0 impact", severities | corrected throughout; see section 8 | — |
| `.coverage` described as empty | corrected (53,248-byte SQLite file) | `logs/81-coverage-counts.log` |

## 1. Mechanical checks — all pass

| Check | Result |
|---|---|
| `cmp -s` with Round 1: `freedomofpress__securedrop-workstation.patch` and `tasket__wyng-util-qubes-10alpha.patch` | identical (rc 0 for both). The other six differ from Round 1, as expected. |
| `sha256sum -c --strict patches/SHA256SUMS.txt` | 8 of 8 OK |
| `sha256sum -c --strict SHA256SUMS.txt` (lane root) | 42 of 42 OK; the only file not listed is the manifest itself |
| `git am --whitespace=error` on fresh `--no-hardlinks` clones | 8 of 8 apply: `origin/main` (wyng-backup, wyng-util-qubes, securedrop-client, securedrop-workstation), `origin/master` (Contents, tfc), and `origin/09alpha`, `origin/10alpha` cloned straight from Codeberg. One commit each, `git diff --check` clean, 0 hard-linked objects. |
| Author and trailer | `faycalbaklouti <faycalbaklouti@users.noreply.github.com>`, exactly one `Co-authored-by: sisyphus-dev-ai` on all 8 |
| Resulting trees | identical to the lane's `work/<slug>` trees (same tree hash, 8 of 8) |
| Upstream branch heads at 10:40 UTC | all 8 base commits are still the current heads (`logs/00-upstream-heads.log`) |
| Source mirrors after the review | 0 modified files |

Log: `logs/01-mechanical.log`. What Round 2 changed relative to the trees I tested in Round 1 (`scratch/interdiff/`): TFC nothing at all; Wyng `main` my fixup plus Carbon's index handling plus one relaxed header check; `09alpha` my fixup tree plus that one line; wyng-util-qubes my fixup, the tag fix and the new XML check; Contents `qvm-block detach` and `qvm-shutdown` in cleanup plus the IPv6 guard; securedrop-client my log fix plus Carbon's export fix.

## 2. Wyng: `tasket__wyng-backup.patch` and `tasket__wyng-backup-09alpha.patch` — ACCEPT, with limits to document

How it was tested: the real `wyng` command line, as root, in a private mount and PID namespace (private `/var/lib`, `/tmp`, `/run`, `/mnt`, loop-mounted Btrfs pools, a `file:` destination standing in for the untrusted storage). No stubs. The `qubes://` and `ssh://` transports were not exercised. "R2" below means stock plus the Round-2 patch.

### 2.1 The attack stays blocked

| Scenario | Stock `main` | R2 `main` | R2 `09alpha` |
|---|---|---|---|
| Encrypted archive swapped for an unencrypted one with the attacker's own UUID: `list`, `verify`, `receive`, `arch-check`, `send` | rc 0 five times; forged restore accepted; next backup readable without the passphrase | rc 3 five times; no; no | rc 3 five times; no; no |
| Same, plaintext re-labelled with the victim's UUID | as above | rc 3 five times | rc 3 five times |
| Machine already has an index; archive first touched by `list`, `verify`, `receive` or `arch-check`; then swapped; then each of the five actions (20 probes per variant) | 20 of 20 accepted | attacker UUID 20 of 20 refused; victim UUID 20 of 20 refused | same |
| Swap right after `arch-init`; swap with `--remap` or `--force-allow-rollback`; swap after a UUID change | accepted | rc 3 in all | rc 3 in all |
| Volume ID `../../pwn` in an unencrypted archive | file with attacker bytes written outside the cache | `DecodeError: Bad vid`, nothing written | same |

Logs: `logs/wyng-s10-*`, `wyng-s60-*`, `wyng-s61-*`, `wyng-s50-*`, `wyng-s52-*`, `wyng-s40-*`. Stock `09alpha` was not re-run (its command line cannot create an archive; the Round-1 logs stand).

### 2.2 Legitimate use keeps working

| Workflow | R2 `main` | R2 `09alpha` |
|---|---|---|
| Full lifecycle and a fresh machine with no cache at all, encrypted and unencrypted archive | 0 failures, 0 failures | 0 failures, 0 failures |
| Two encrypted drives in turn at one URL; re-created archive; `--meta-dir`; key agent; paths with a space or a single quote (26 probes) | 26 of 26 rc 0 | 25 of 26 rc 0; the 26th is `--change-uuid`, an option that does not exist on `09alpha` (usage error) |
| UUID change (`--change-uuid` on `main`, `setproperty --prop=uuid` on `09alpha`), then use, then swap | rc 0, rc 0, swap refused | rc 0, rc 0, swap refused |
| Deliberate encrypted to unencrypted re-creation with `arch-init` | rc 0 | rc 0 |
| Rollback protection (storage puts back an older copy of the same archive) | refused exactly as on stock; override works; still noticed for drive A after drive B was used | same |
| Damaged local cache, destination genuine: cached `archive.ini` cut to 60 or 10 bytes, empty, random bytes, one byte flipped, deleted; cache directory deleted; index file cut off or deleted | repairs itself: `list`, `list`, `send` all rc 0 | same |

Two kinds of local damage are not repaired, and neither is caused by the patch: a missing or cut-off cached `archive.salt` gives rc 1 with a Python traceback on stock and on R2 `main` alike (R2 `09alpha` repairs the cut-off one, not the missing one); an index file that is valid JSON of the wrong type fails every time on stock and on R2 `09alpha`, and fails once and then works on R2 `main`. Logs: `logs/wyng-s20-*`, `wyng-s30-*`, `wyng-s50-*`, `wyng-s51-*`, `wyng-s52-*`.

### 2.3 Where the protection does not apply

`SUMMARY.md` lists three known limits. I confirmed all three, and found four more that belong in the same list. L1, L2, L4, L5 and L6 are cases where a swap is still accepted, exactly as on stock. L3 and L7 are the opposite kind: legitimate use that the patched tool refuses and stock allows.

| | Situation | Result on R2 (both branches unless noted) | In "Known Limits"? |
|---|---|---|---|
| L1 | First contact, no cache at all | accepted | yes (1) |
| L2 | Index file `cached` deleted or cut off, cache directories kept | attacker-UUID swap accepted; victim-UUID swap still refused | yes (2), confirmed including the part in brackets; the text says "deleted manually", a cut-off file behaves the same |
| L3 | One encrypted and one unencrypted drive at the same URL | the unencrypted drive is refused once the encrypted one is known | yes (3) |
| L4 | The cached `archive.ini` is missing, empty, or damaged in its first 17 bytes (or the cache directory is gone), **and** the destination is swapped | accepted, both variants. Damage further in (cut at 60 bytes, a flipped byte, the salt file) keeps the protection. | **no** |
| L5 | The same destination typed with another spelling: trailing slash, `file:///…`, `/./`, `//` | attacker-UUID swap accepted; with the exact original spelling it is refused | **no** |
| L6 | After upgrading from unpatched Wyng: an archive that was only ever read under the old version | swap before the first use with the patched version is accepted; after one use it is refused. Tested on `main` only. | **no** |
| L7 | After upgrading: under the old version the user had replaced an encrypted archive by an unencrypted one at the same URL | the user's own archive is now refused (`Encrypted cache, not present on remote!`), also with `--remap` and `--force-allow-rollback`. It works again after deleting the stale `a_…` cache directory by hand. Tested on `main` only. | **no**; needs the recovery step |

L4 is the other side of the self-repair that Round 1 asked for: the first 17 bytes of the cached file are the only local record that the archive was encrypted. The storage owner cannot cause that damage, so both events have to coincide. L5 exists because the check compares the literal `--dest` string. Wyng itself normalises the path before using it, so comparing the normalised form closes L5; the optional fixups do that in about ten lines (5 spellings then all rc 3, and the downgrade, lifecycle, rotating-drive, edge and read-only scenarios are unchanged on both branches: `logs/wyng-*-r2opt*.log`, lane suites 7 of 7 and 8 of 8 in `logs/61-lane-suites-on-fixups.log`). Logs for the limits: `logs/wyng-s51-*` (second part), `wyng-s53-upgrade-stale-r2.log`, `wyng-s54-url-and-v2-*.log`. A destination whose `archive.ini` is replaced by an old "V2"-style text file is refused by stock and patched alike (rc 1).

### 2.4 Other points

- The patched `09alpha` takes its single-instance lock at `/run/wyng.lock` when run as root. That is fine on a real system, but it is a host-wide file: two sessions testing it on one host collide (see section 10), and a second instance ends with a raw `BlockingIOError` traceback.
- Lane suites, re-run on my clones: `main` 7 failed on stock, 7 passed on R2; `09alpha` 8 failed, 8 passed. The `09alpha` suite needs the `zstd` Python module (3 of 8 pass without it); the `main` suite runs 6 passed, 1 skipped without it. The Round-1 complaint (it failed when `zstd` was present) is fixed.
- `SUMMARY.md` says the dev-branch suites leave "zero `/tmp` leftovers". Run in a private `/tmp` and `/run`, the `09alpha` suite leaves 39 entries under `/tmp/wyngrpc/` and a `wyng-debug` directory (with `archive.ini`, `err.log` and helper files) under `/run/user/<uid>/wyng-agent-<uid>/`; the `10alpha` suite leaves 2 entries and the same directory. The old `/tmp/wyng*` directories are gone, so this is better than Round 1, but not zero (`logs/60-lane-suites.log`).
- The summary's two statements about stock `09alpha` (the `ci_mode` check of commit `ccdda94` is swallowed by the same `except Exception`; `_save_overview()` writes an empty index because of a leading `/` in `os.path.join`) are correct by reading the source.

## 3. wyng-util-qubes: `tasket__wyng-util-qubes.patch` and `…-10alpha.patch` — NEEDS-CHANGE

How it was tested: the real `wyng-util-qubes` script driving the real `wyng`, in the same private namespace. `qubesadmin.Qubes()` is replaced by a small stand-in for qubesd (`tests/wuq/fakequbes.py`); the backup `qubes.xml` parser is the real `Core3Qubes` from an unmodified `qubes-core-admin-client` `release4.3` checkout. So this is the real tool end to end, but not a live dom0. "R2" is stock plus the Round-2 patch; "R2 + fixup" adds `fixups/tasket__wyng-util-qubes.r2-fixup.diff`.

### 3.1 Round-1 problems: fixed

| Check | Stock | R2 |
|---|---|---|
| Normal lifecycle through the command line (create, backup, list, verify, restore over damaged state, restore on an empty machine, prune, delete), with stock Wyng and with R2 Wyng | 0 failures | 0 failures, 0 failures |
| Python API with a passphrase, key agent on: create, three backups, verify, prune of the middle session, delete | works | works; session really pruned, volume really deleted |
| Same with `--authmin=0` (every call must carry the passphrase) | backup already fails | all rc 0; pruned; deleted |
| Where `--passcmd` sits in the argument list for `verify`, `prune`, `delete` | not passed at all | position 1, before the action and before `--` (Round-1 patch: after `--`) |
| Symlink `notes.txt` in a forged metadata tar | secret copied into dom0's VM directory and readable from storage after the next backup | restore rc 1, nothing copied |
| One setting refused during restore | tag removed anyway | `backup-restore-in-progress` kept, rc 2 |

Logs: `logs/wuq-q10-*`, `wuq-q20-*`, `21-wuq-argv-probe.log`, `wuq-q30-*`, `wuq-q50-*`. The passphrase note in the summary (archives created through the old API with a glob, double space or leading dash must be opened once with the altered string) is confirmed again in `logs/wuq-q40-*`.

### 3.2 New problem: honest backups that can no longer be restored

`_safe_extract_qubes_metadata_tar()` now runs the DOCTYPE check on **every** `.xml` member of the metadata tar and raises on the first one that has a DOCTYPE or is not well-formed. `list --session`, `verify` and `restore` all go through it.

| What `/var/lib/qubes` holds when the backup is made | Stock | R2 | R2 + fixup |
|---|---|---|---|
| nothing unusual | backup, list, verify, restore rc 0 | all rc 0 | all rc 0 |
| a cut-off boot-time copy `backup/qubes-<date>.xml` | all rc 0, data restored | backup rc 0, then **list rc 1, verify rc 1, restore rc 1, data not restored** | all rc 0, data restored |
| a user file `custom.xml` that is not XML | all rc 0 | same lock-out | all rc 0 |
| a user file with a harmless `<!DOCTYPE html>` | all rc 0 | same lock-out | all rc 0 |
| the qube's own `firewall.xml` is a 0-byte file | all rc 0 (the empty file is copied back) | same lock-out, for every qube in the session | list and verify rc 0; restore rc 2: data restored, that one qube reported and left tagged |

The message is `ValueError: Malformed XML in backup/qubes-2026-12-01T00:00:00.xml: unclosed token: line 4, column 78`, with a traceback. The backup step gives no warning. The data is not lost: a backup made with the R2 tool while `backup/` held one cut-off and one empty copy fails to restore with R2 (rc 1) and restores completely with stock and with R2 plus the fixup (`logs/wuq-q62-cross-restore-*.log`). But a user who only has the patched tool is stuck at the moment they need the backup. Logs: `logs/wuq-q61-xml-edge-*.log`.

`tasket__wyng-util-qubes-10alpha.patch` has the same code. Shown with the real `get_qubes_metadata()`, tar extractor and parser (Wyng's `receive()` replaced by a no-op, so this one is a source-bound test, `tests/wuq10/test_xml_lockout.py`): stock `10alpha` reads all four honest tars and accepts a DOCTYPE; the patch refuses the DOCTYPE and also all four honest tars (4 failed, 3 passed); patch plus fixup: 7 passed (`logs/62-wuq10-xml-lockout.log`).

### 3.3 The fixup

`fixups/tasket__wyng-util-qubes.r2-fixup.diff` and `fixups/tasket__wyng-util-qubes-10alpha.r2-fixup.diff` (11 insertions, 5 deletions each; they apply on top of the Round-2 patches on fresh clones and give exactly the trees tested, `logs/02-fixups-apply.log`):

1. do not check every `.xml` at extraction;
2. check `qubes.xml`, the one file that is parsed, right before parsing it;
3. a bad `firewall.xml` fails that one qube (it is reported and keeps its `backup-restore-in-progress` tag) instead of stopping the whole restore with a traceback.

With the fixup on `main`: lifecycle 0 failures, API run unchanged, symlink still refused, tag still kept, all eight DOCTYPE cases of 3.4 still refused, all five rows above as in the last column; lane suites still 5 of 5 and 3 of 3 (`logs/*r2fix*`, `logs/61-lane-suites-on-fixups.log`).

### 3.4 The DOCTYPE check itself is sound

Forged metadata volume in an unencrypted archive (the precondition the summary states):

| Forged file | Stock, lxml 4.9.4 | Stock, lxml 5.2.1 | R2, both | R2 + fixup, both |
|---|---|---|---|---|
| `qubes.xml`: external entity pointing at a root-only file, used in a qube feature | restore rc 0 and **the file's content is set as a feature of the restored qube** | parse fails, rc 1, nothing read | rc 1 | rc 1 |
| `qubes.xml`: internal entity | rc 0, text substituted | rc 0, text substituted | rc 1 | rc 1 |
| `qubes.xml`: DOCTYPE with no entity | rc 0 | rc 0 | rc 1 | rc 1 |
| the qube's `firewall.xml` with a DOCTYPE and external entity | installed as the qube's `firewall.xml` | installed | rc 1, not installed | rc 2 for that qube, not installed |

So the summary's version statement is right: the file read needs lxml older than 5.0. Which lxml the lab's dom0 has is still unverified. I also tried 15 encodings and layouts against the check and the parser (BOMs, UTF-16 with and without BOM, a DOCTYPE written in UTF-7, parameter entities): none passes the check and still expands an entity, with either lxml (`logs/22-wuq-xml-differential.log`, source-bound). Logs: `logs/wuq-q60-doctype-*.log`.

### 3.5 What "tag kept after a failed restore" covers

| Failure | Stock | R2 |
|---|---|---|
| A setting cannot be applied | tag removed | tag kept |
| The qube's data cannot be restored (a stored chunk is damaged, Wyng reports `Bad hash`) and the qube already existed | tool stops with rc 1; the volume is left half written; **no tag** | same: half-written volume, **no tag** |
| Same, but the qube was created by this restore | tag stays (on every qube created so far, including healthy ones) | same |

The patch does what its commit says. The summary sentence "preserve the tag when restoring a VM fails" is wider than that: for an existing qube whose data restore fails, nothing changed, because the tag is only added later, in the settings loop. Either narrow the sentence or add the tag before the data is received. Log: `logs/wuq-q51-*.log`.

## 4. `maqp__tfc.patch` — ACCEPT

The Round-2 tree is byte-for-byte the Round-1 lane patch plus my Round-1 fixup. Every Python process that touched the stock tree ran under `prlimit --as=2147483648`; stock raised `MemoryError` within seconds and nothing was killed by the kernel. All of this is source-bound testing with dummy queues, not a running TFC installation.

Well-formed packets delivered, real `process_dispatcher()` (Receiver) and real `process_gateway_dispatcher()` (Relay); both columns were identical in every row (`tests/tfc/table2.py`, `logs/40-tfc.log`):

| Scenario | Stock | R2 |
|---|---|---|
| Link down, 5,001 packets lost (with and without resend tracking) | 4 of 4 | 4 of 4 |
| Link down, 19,999 packets lost | 4 of 4 | 4 of 4 |
| Gap of 2^40 with resend tracking | `MemoryError` | 3 of 3 |
| Malformed frame numbered 2^64−1, then the real stream | `MemoryError` | 3 of 3 |
| Well-formed frame numbered 2^40, then the real stream | 2 of 4 | 4 of 4 |
| Peer restarted and counts from 1 again (was at 9000) | 2 of 4 | 4 of 4 |
| Well-formed frame numbered 3,999 ahead (inside the window), then the real stream, resend tracking off | 3 of 6 | 3 of 6 |
| Replayed old packet inside the window | dropped | dropped |

The second-to-last row marks the edge of the fix: a well-formed frame inside the 5,000 window still makes the receiver drop the packets it jumped over, on stock and patched alike. The packet number is not authenticated and the Networked Computer can drop traffic anyway, so the summary's "robustness fix; no security impact demonstrated" is the right label.

Lane suite: 6 failed and 1 passed on stock (the passing one is the pinned-hash test, which stock also satisfies), 7 passed on R2. Pinned hashes with `b2sum`: 254 of 254 entries match on R2 and `PINNED_HASHES_DIGEST` equals the digest of `pinned_hashes.txt`; all 15 changed source files are pinned. Upstream's signature over `install.sh` is good on stock and bad on R2, as the summary says. The summary's "`reed_solomon` `cargo test`" runs 0 tests; it only shows that the crate builds.

## 5. `Qubes-Community__Contents.patch` — ACCEPT

**ExpressVPN kill switch, real packets.** Four network namespaces, the ProxyVM loaded with the unmodified upstream `qubes-ipv4.nft`, `qubes-ipv6.nft` or `qubes-ipv6-disabled.nft` (extracted from `qubes-core-agent-linux` `origin/release4.3`), uplink in interface group 1 and the vif in group 2 as on Qubes, the `qubes-nat-accel` flowtable loaded, kill-switch text cut from the guide file itself, `tcpdump` on the upstream side of `eth0`. A veth named `tun0` stands in for the tunnel. Counts are ICMP echo requests (of 3) and TCP SYNs (of 1) seen.

| Kill switch | IPv6 in the qube | VPN down, cleartext IPv4 on `eth0` | VPN down, cleartext IPv6 on `eth0` | VPN up, IPv4 via `tun0` | VPN up, IPv6 via `tun0` | Snippet output |
|---|---|---|---|---|---|---|
| none | on | **3 + 1** | **3 + 1** | 3 + 1 | 3 + 1 | — |
| old guide, no `iptables` binary | on | **3 + 1** | **3 + 1** | 3 + 1 | 3 + 1 | 2 error lines |
| old guide, `iptables-nft` present | on | 0 | **3 + 1** | 3 + 1 | 3 + 1 | none |
| Round-2 guide | on | 0 | 0 | 3 + 1 | 0 (all IPv6 dropped) | none |
| none / old guide without `iptables` | off | **3 + 1** | 0 | 3 + 1 | 0 | — / 2 error lines |
| old guide with `iptables-nft` | off | 0 | 0 | 3 + 1 | 0 | none |
| Round-2 guide | off | 0 | 0 | 3 + 1 | 0 | none (Round 1 printed two errors here) |

Log: `logs/52-contents-vpn-killswitch-netns.log`. The summary's two conditions (IPv4 leaks only when the `iptables` command is missing; IPv6 only when IPv6 is on for the qube) and its note that the new rules drop all IPv6 are confirmed.

**`mount_lvm_image.sh`.** Three kinds of evidence, none of them a live dom0:

| Check | Result |
|---|---|
| Model with stand-in `qvm-*` tools that apply the two Qubes rules (attach and detach need a running qube; remove needs a halted one) | order is create, start, attach, run, detach, shutdown, remove, QubesDB cleanup; the device is attached while the session runs; 0 qubes and 0 QubesDB entries left |
| Same model, failure paths | `qvm-shutdown` fails: falls back to `qvm-kill`, then removes; `qvm-start` fails, attach fails, or TERM during the session: cleanup still leaves nothing behind |
| The rules themselves | confirmed in `qubes-core-admin` `release4.3` source: `devices.py` raises "VM not running, cannot attach device" for a halted qube; `app.py` raises `QubesVMNotHaltedError` when a running qube is deleted |
| The real Qubes 4.3 command-line parsers (`qubes-core-admin-client` `release4.3`, qubesd replaced by upstream's own test double) with the exact argument shapes of the script, including `--` | 9 of 9 accepted under Python 3.12 and Python 3.13; `qvm-block attach -- VM dom0:DEV` sends the same Admin API call as without `--` |

Logs: `logs/50-contents-scripts-model.log`, `logs/51-contents-real-parsers.log`. The two copy helpers behave as in Round 1 (stock fails on both test file names; patched delivers both). All five edited scripts pass `bash -n` and `shellcheck -S warning`. Lane suite: 7 failed on stock, 7 passed on R2. The summary keeps the note that the script needs one run on a real dom0; that is still true.

## 6. `freedomofpress__securedrop-client.patch` — ACCEPT

Upstream suites on fresh clones (`logs/70-sdc-upstream-{base,r2}.log`):

| Suite | Stock `72630be` | R2 |
|---|---|---|
| `proxy`: `cargo build --locked` with `-D warnings` | builds, 0 warnings | builds, 0 warnings |
| `proxy`: `cargo test --locked` | 6 passed | 6 passed |
| `proxy/tests` against the binary of each tree (`test_configure_onion_service.py` left out: needs the `qubesdb` module) | 30 passed | 30 passed |
| `export/tests` | 110 passed, 14 skipped | 110 passed, 14 skipped |
| `log/tests` | 21 passed | **21 passed** (Round-1 patch: 20 passed, 1 failed) |
| lane suite | 4 failed, 1 passed | 5 passed |

`safe_extractall()` with a tar that holds an explicit empty directory, nested and implied directories, a directory entry after its file, setuid and sticky modes, absolute names inside the destination and an in-tree symlink, under umask 000, 002, 022 and 077 (`tests/sdc/extract_modes.py`, `logs/71-sdc-extract-modes.log`):

| Tree | Python | Path taken | Every directory 0700, no file with group, other or special bits | FIFO, device, `../`, outside names, outside links (8 cases) |
|---|---|---|---|---|
| Round-1 tree (before Carbon's fix) | 3.12.3 | `filter="data"` | **no**: leaf directories 0777, 0775 or 0755 depending on umask, and the absolute names landed under `<dest>/srv/…` | — |
| R2 | 3.12.3 | `filter="data"` | yes, all four umasks | 8 of 8 refused |
| R2 | 3.11.2 (Debian 12 container) | fallback, no `filter` parameter | yes, all four umasks | 8 of 8 refused |
| Stock | both | — | yes | 6 of 8 refused; FIFO and device entries accepted |

The Cargo `target/` directories created in my two clones were removed (the lane suite's own cleanup fixture deletes them; none is left). The TypeScript changes were again not executed; the summary now says so.

## 7. `freedomofpress__securedrop-workstation.patch` — ACCEPT as hardening

Byte-identical to Round 1. Upstream's local suite, with `sudo`, `qvm-run`, `qubesctl` and `qvm-prefs` replaced by commands that refuse and a `gpg2` shim: stock 257 passed, 2 failed, 238 skipped; R2 257 passed, 2 failed, 238 skipped; the same two tests fail on both because of my `sudo` guard (`logs/72-sdw-upstream.log`). Lane suite: 4 failed and 1 passed on stock, 5 passed on R2. The summary now describes every item as hardening with no boundary crossed, which matches Round 1.

## 8. `SUMMARY.md` and `coverage.md`

| Asked for | Result |
|---|---|
| 0 QSBs | yes, in both files |
| All 8 patches in `02-outside-threat-model-worth-fixing` | yes, in both files |
| `03-community-vpn-guides-leaks` cross-reference for the ExpressVPN guide, pointing at the forum copy | yes, and the read-only state of the repository is stated |
| The practical UUID swap leads rank 1 | yes; the same-UUID variant follows with its precondition |
| No stubbed test called "live" | yes: "live" appears three times in `SUMMARY.md`, each time to say that no live dom0 test was done; not at all in `coverage.md` |
| `Set changed size during iteration` withdrawn | yes, in rank 4, marked as refuted |
| Evidence tiers kept apart | yes: real command line in a private namespace, real packets in network namespaces, compiled binary, source-bound suites, stand-in models and reading are named separately |
| Numbers | file and line totals reproduce exactly (1,219 files; 223,573 and 223,742 lines; every per-repository row; 6,660 and 876 lines on the dev branches). Test counts reproduce: 7, 8, 5, 3, 7, 5, 7, 5 for the lane suites; 26 of 26; 254 of 254; 21, 110 + 14, 6, 30; 257 + 2 + 238. |
| AWS addresses, instance IDs, secrets | none found in `SUMMARY.md`, `coverage.md`, the patches, tests or logs |

Corrections still needed, most important first:

| Where | Problem | Suggested change |
|---|---|---|
| Ranks 3 and 4, hardening item | The DOCTYPE check locks users out of honest backups (section 3.2). | Apply the fixups, or do not call these two patches verified fixes. |
| "Known Limits" | Four situations are missing: L4, L5, L6, L7 in section 2.3. | Add them; give the recovery step for L7; either add L5 or apply the optional fixup. |
| Rank 3 (C) and rank 4 (B), "preserve the tag when restoring a VM fails" | True for a failed setting. For a failed data restore of an existing qube nothing changed (section 3.5). | "…when a settings step of the restore fails". |
| Rank 5, "loaded onto real Qubes 4.3 `qubes-ipv4.nft` + `qubes-ipv6.nft`" | The lane's log was made with my Round-1 script, which read the files from the lab's patched working tree (one extra rule in each). My mistake, see section 9. The result is the same with the upstream files. | Cite `logs/52-contents-vpn-killswitch-netns.log` of this review, or re-run with files taken from `origin/release4.3`. |
| Ranks 2 and 4, "(zero `/tmp` leftovers)" | 39 and 2 entries stay under `/tmp/wyngrpc/`, plus a `wyng-debug` directory under `/run/user/<uid>/`. | Say what is isolated and what is not. |
| `coverage.md`, "Stars" column | Five cells are copies of another row. Hosting APIs today: `wyng-util-qubes` has 3 on Codeberg and 13 on its archived GitHub copy (table says 268); `securedrop-export` 4, `securedrop-log` 1, `securedrop-proxy` 7 (table says 59 for each). The 268 for `wyng-backup` is the archived GitHub copy; Codeberg shows 9. | Correct the five cells (`logs/80-stars.log`). I did not check this column in Round 1. |
| Rank 7 evidence | "`reed_solomon` `cargo test`" runs 0 tests. | "builds". |
| Rank 5 evidence, lane log `e2e-contents-netns-and-scripts.log` | The model run in that log shows `qvm-kill`, not the `qvm-block detach` and `qvm-shutdown` calls the text describes, because my Round-1 stand-ins did not have them. | Cite `logs/50-contents-scripts-model.log` of this review. |
| Lane logs `e2e-wyng-{main,09alpha}-cli.log` | The second block is labelled "s10-downgrade same" but ran in swap mode; the real same-UUID run is the last block. | Fix the label. |
| `coverage.md` row 5, "All 19 `code/` scripts" | `code/` has 20 tracked files: 18 scripts and 2 documents. | "18 scripts". |
| Lane suites | `09alpha` needs the `zstd` Python module for 8 of 8; `main` gives 6 passed, 1 skipped without it. | State the requirement. |

## 9. Corrections to my own Round-1 review

1. **Kill-switch test files.** Round 1, section 5, said the ProxyVM was loaded with "the real `qubes-ipv4.nft` and `qubes-ipv6.nft` from the Qubes 4.3 agent". The script read them from `/srv/qubes-lab/repos/qubes-core-agent-linux`, which is on the lab's `fix/security-hardening` branch and has one added rule (`iifgroup 1 counter drop`) in each file. No interface was in group 1 in that test, so the rule could not match, and the Round-2 run on unmodified upstream files (with `eth0` in group 1 this time) gives the same table. The Round-1 sentence was still wrong.
2. **10alpha patch.** Round 1 accepted it "with caveats" without running it end to end. The lock-out of section 3.2 was already in it.
3. **Namespace claim.** Round 1, section 9, said my Wyng runs were confined to private namespaces. `/run` was not private, and the patched `09alpha` puts its lock at `/run/wyng.lock`, so my Round-1 runs of that tree used a file on the shared host. The Round-2 harness makes `/run` private.
4. **"Real parser".** The Round-1 `qubes-core-admin-client` clone was also the lab's patched branch. `backup/core3.py` and `tags.py` are identical to upstream there, so the conclusions stand; Round 2 uses an unmodified `release4.3` checkout.
5. **09alpha "all scenarios pass".** One of the 26 probes (`--change-uuid`) returned a usage error on `09alpha` because the option does not exist there. Round 2 tests the equivalent command.

## 10. Incidents and hygiene

- **Lock collision, 10:50–10:52 UTC.** My first four `09alpha` runs all failed with `BlockingIOError` because another session on the host was testing the patched `09alpha` and held `/run/wyng.lock`. My runs opened that file but never got the lock, so they did not disturb the other session. The four logs are kept in `logs/invalid-lock-collision/` and are not used. All `09alpha` results in this review come from re-runs with a private `/run`.
- **A bug in my own new scripts.** In S51, Q60 and Q61 (and two probes of S52) the return code was read after a pipe and was stale. The first outputs are kept in `logs/invalid-stale-rc/`; the scripts were fixed and re-run. Two first-draft scenarios (Q20 pruned nothing because Wyng never prunes a volume's latest session; Q51 restored from a local snapshot) are kept in `logs/superseded/` with a note.
- **Memory.** No unlimited run against stock TFC. No kernel OOM kill.
- **Outside the workspace.** Three things: `/run/wyng.lock` was opened as described; the usual tool caches in the user's home directory were used (Cargo registry, container storage); and my `pip list` calls at 10:46 UTC plus one inline `import lxml` wrote 1,036 Python bytecode cache files (`__pycache__/*.pyc`) into the three Python environments of my Round-1 workspace. No other file there changed and the Round-1 checksum manifest still verifies. Nothing else was written outside this workspace. Scenario runs used private `/tmp`, `/var/lib`, `/run` and `/mnt`; pytest runs used a base directory inside the workspace or a private `/tmp`. Containers ran with `--rm` from images already on the host (`debian:12`, which fetched Debian's `python3` package inside the container, and `python:3.13-slim`; one probe of another existing image found no Python in it).
- **Shared paths on the host, left in place:** `/run/wyng.lock` (used by several sessions; see the first point), and, from other sessions, `/run/user/1000/wyng-agent-1000/`, about 210 entries in `/tmp/wyngrpc/`, root-owned `/tmp/wyng-debug`, and the 645 MB Cargo `target/` directory inside `lane-c1-top-community/work/freedomofpress__securedrop-client/` that Round 1 already reported. `lane-c1-round2/` has no `target/` directory.
- **Clean-up.** Loop images (3.8 GB), temporary directories and the Cargo `target/` directories of this review are deleted; no loop device is left bound to the workspace. About 155 MB remain (clones, logs, tests, fixups). The Python environments of `verify-fable-c1/` are reused (see the bytecode note above); another session was using the same environments at the same time.

## 11. Not done

- No test on a live dom0 or in real qubes. Still unverified there: `mount_lvm_image.sh`, the `qubes://` and `qubes-ssh://` transports of Wyng, Salt reading `config.json` at mode 0600, and which lxml the lab's dom0 ships.
- wyng-util-qubes ran against a stand-in for qubesd, not qubesd.
- `10alpha` was tested source-bound only (lane suite plus `tests/wuq10/`); my end-to-end harness drives the `main` tool.
- Limits L6 and L7 were tested on Wyng `main` only (stock `09alpha` cannot create an archive).
- The Electron app's TypeScript changes were not executed. TFC was not run as an installed system.
- The `arch-sync`, KDF and `--clean` items of the `09alpha` patch were not tested beyond the lane suite.
- No second model took part.

## 12. How to reproduce

All commands run on the lab host from `verify-fable-c1-r2/`. Scenario scripts create private namespaces with `sudo unshare` and write only inside the workspace. Variants: `base` (stock), `r2` (stock plus Round-2 patch), `r2fix` (plus the required fixup), `r2opt` (plus the optional fixup); prefix `09alpha-` for the dev branch.

| What | Command | Log |
|---|---|---|
| Mechanical checks | `bash tests/mech/step1.sh` | `logs/01-mechanical.log` |
| Wyng scenarios | `bash tests/wyng/run.sh <s10-downgrade\|s20-lifecycle\|s30-regress\|s40-traversal\|s50-edges\|s51-damaged-cache\|s52-misc\|s54-url-and-v2\|s60-readonly-first\|s61-readonly-matrix> <variant> [mode]` | `logs/wyng-<scenario>-<variant>[-mode].log` |
| Wyng upgrade scenario | `CREATOR=base bash tests/wyng/run.sh s53-upgrade-stale r2` | `logs/wyng-s53-upgrade-stale-r2.log` |
| wyng-util-qubes scenarios | `[KIND=… TAGSFX=…] bash tests/wuq/run.sh <q10-e2e\|q20-api\|q30-symlink\|q40-passphrase\|q50-restore-error-tag\|q51-receive-fail-tag\|q60-doctype\|q61-xml-edge\|q62-cross-restore> <base\|r2\|r2fix> <wyng variant>` | `logs/wuq-<scenario>-wuq_<v>-wyng_<v>[-tag].log` |
| The lock-out, shortest form | `KIND=oldcopy TAGSFX=oldcopy bash tests/wuq/run.sh q61-xml-edge r2 base`; expected last line `SUMMARY q61 wuq=r2 kind=oldcopy backup_rc=0 list_rc=1 verify_rc=1 restore_rc=1 data_restored=no`; with `r2fix` instead of `r2` all four are 0 and `data_restored=yes` | `logs/wuq-q61-xml-edge-*-oldcopy.log` |
| Lane suites in a private `/tmp` and `/run` | `bash tests/mech/lane-suite.sh <0\|1> <python> tests/lane-r2/<file> <ENV>=<clone>` | `logs/60-lane-suites.log` |
| TFC | `TFC_REPO=$PWD/clones/maqp__tfc-<base\|r2> prlimit --as=2147483648 python3 tests/tfc/table2.py` (never without `prlimit`) | `logs/40-tfc.log` |
| VPN kill switch | `sudo unshare -m -n --propagation private bash tests/contents/vpn-killswitch-netns-r2.sh <none\|old-noipt\|old-ipt\|new> <v6on\|v6off>` | `logs/52-contents-vpn-killswitch-netns.log` |
| Community scripts (model) | `sudo unshare -m --propagation private bash tests/contents/scripts-model-r2.sh <base\|r2>` | `logs/50-contents-scripts-model.log` |
| Real Qubes parsers | `PYTHONPATH=clones/qubes-core-admin-client:tests/contents/realparsers/distinfo python3 tests/contents/realparsers/test_dashdash.py` | `logs/51-contents-real-parsers.log` |
| securedrop-client | `bash tests/sdc/run-upstream.sh <base\|r2>`; `python3 tests/sdc/extract_modes.py clones/freedomofpress__securedrop-client-<v> <scratch dir>` | `logs/70-*`, `logs/71-*` |
| securedrop-workstation | in `clones/freedomofpress__securedrop-workstation-<base\|r2>`: `QT_QPA_PLATFORM=offscreen PATH=<workspace>/tests/sdw-env/fakebin:$PATH <verify-fable-c1>/venv-sdw/bin/python3 -m pytest -q tests` | `logs/72-sdw-upstream.log` |

Checksums of this review, the fixups, tests and logs: `SHA256SUMS.txt` in this directory.
