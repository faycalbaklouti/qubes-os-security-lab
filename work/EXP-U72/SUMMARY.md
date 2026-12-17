# EXP-U72: dom0 update chain leftovers (UpdateVM side, hostile UpdateVM end to end, rpmcanon fuzzing, templates, delta RPMs, Obsoletes)

No security finding. A compromised UpdateVM that chooses which signed packages and which bytes reach dom0 could not
get dom0 to install anything beyond what the signatures allow, in any of the paths this lane covered. Nothing was
queued, posted or mailed.

## Live run (private nested Qubes OS 4.3.2 lab on aws)

Lab: QEMU/KVM on aws (host boot_id `01ef7bf1-d7c3-428f-b267-d98f2b13ad88`, KSM off at L0), dom0 boot_id
`a4039fcc-f4f9-4459-8c6c-6d4b3a4d4fb0`, installed from the signed R4.3.2 ISO and updated from `current` and
`security-testing` during R1 (qubes-core-dom0-linux 4.3.26, qubes-core-admin-client 4.3.36, qubes-rpm-oxide
0.2.9, rpm 4.20.1, dnf5 <public-ip>, xen-hypervisor 4.19.6-9 installed; running Xen 4.19.5, which these tests don't
depend on). The stand-in UpdateVM was an AppVM `standin-updatevm` (fedora-44-xfce) set as the global UpdateVM, with
`qubes-download-dom0-updates.sh` and `qvm-template-repo-query` bind-mounted by `live/standin/fake-download.sh` and
`fake-repo-query`; crafted transfers came from `live/standin/sender.py`. Everything on the dom0 side was the shipped
code. Logs: `live/*.log`.

| Case | What the UpdateVM did | dom0 result |
|---|---|---|
| R1 | real sys-firewall, `qubes-dom0-update -y --enablerepo=qubes-dom0-security-testing` | exit 0; dom0 updated from the ISO's 4.3.23 to qubes-core-dom0-linux 4.3.26, admin-client 4.3.36, xen 4.19.6-9 |
| R2 | real sys-firewall, `qvm-template install debian-13-minimal` | exit 0; 4.3.0-202607181310 installed, boots (Debian 13.6) |
| H0 (control) | `qubes-dom0-update -y gpgverify`; the UpdateVM serves the Fedora-signed package | received and taken into dom0's repository; dnf5 stops on a dependency the stand-in didn't serve (`nothing provides redhat-rpm-config < 343`), nothing installed |
| H0a (control) | `qubes-dom0-update -y fedora-obsolete-packages`; the UpdateVM serves the signed package | received and taken into dom0's repository; `Nothing to do.`, not installed (see the lab notes) |
| H0b (control) | `qubes-dom0-update --action=reinstall qubes-core-dom0-linux`; the UpdateVM serves the signed 4.3.26 build | exit 0, reinstalled (install time from 1797478437 to 1797480182): the hostile delivery path works end to end |
| H1 | serves only older Qubes-signed builds (4.3.22, 4.3.23) of installed qubes-core-dom0-linux 4.3.26 | packages received and checked, nothing installed; 4.3.26 stays |
| H1b | same, while the user asks for `qubes-core-dom0-linux` | `already installed`, `Nothing to do` |
| H2 | adds Fedora-signed `fedora-obsolete-packages` to a routine update | taken into dom0's repository, exit 0, not installed (it obsoletes nothing installed) |
| H3 | payload byte flipped, header byte flipped, package signed by an untrusted key | each: `Error canonicalizing ...` (`Package is corrupt`, `Signature forged!`, `No key available!`), exit 1, nothing installed |
| H4 | a real delta RPM named `.rpm` | `Error canonicalizing ...`, exit 1 |
| n01 | file `../escape.rpm` | unpacker status 84 (EILSEQ), no file outside the temp dir |
| n02 | file `sub/inner.rpm` | status 2 (ENOENT: no directory) |
| n03-n05 | directory, symlink to `/etc/shadow`, FIFO, each named `*.rpm` | status 22 (EINVAL) |
| n06, n07 | `repomd.xml`, `-rf.rpm` | unpacked, then `sent unexpected file` (name rule) |
| n08, n09 | escape byte, invalid UTF-8 byte in the name | status 84 (EILSEQ) |
| n10 | 300-character name | status 36 (ENAMETOOLONG) |
| n11 | the same name twice | status 17 (EEXIST) |
| n12 | 4,097 files | status 122 (EDQUOT) at the 4,097th |
| n13 | empty transfer | exit 0, nothing to install |
| n14 | one file and no end-of-transfer marker | status 121 (EREMOTEIO) |
| n15 | a valid Fedora-signed package plus `extra.txt` | both unpacked, then `sent unexpected file`; the whole set is dropped and the valid package is not installed either |
| T1 | dom0 asks for debian-12-minimal, the UpdateVM sends the signed debian-13-minimal package | `Downloaded package does not match expected template name`, no qube created |
| T2 | `qvm-template upgrade`: the UpdateVM claims build `209912310000` and sends the older signed `202510232142` | `Template 'debian-13-minimal' of higher version already installed, skipping...`; installed release stays `202607181310` |
| T3 | template search answered with a path-like name | `qubes.TemplateSearch failed: unexpected data format` |
| T4 | local unsigned template package (`--nogpgcheck`) whose `template.conf` asks for privileged settings | only `gui`, `qrexec`, `net.fake-*` and the menu lists applied; `virt-mode=pv`, the kernel name, `linux-stubdom=0`, `autostart`, `provides_network`, `netvm`, `default_dispvm`, `qrexec_timeout` and a `service.*` key ignored |

The `rpm -qa` digest (sha256 of the sorted list) was `09c2a159859a9460` at the start and at the end of the hostile
phase (`hostile.log` lines 48 and 434). Every case ended with no `/var/tmp/qubes-updates-tmp*` left and no
`escape.rpm` or `inner.rpm` under `/var`, `/tmp` or `/root`, and the hostile, rerun and retry phases each ended
with `rpm -V` clean for qubes-core-dom0-linux and qubes-rpm-oxide. Of the reruns, only H0b installed anything: the reinstall of the same
build.

Lab notes: 3 of the 28 transfers through the stand-in failed on a qrexec data-vchan timeout in this nested lab (the
first runs of n14, n15 and H0a; H0a's qrexec log also shows `gnttab: error: mmap failed: Invalid argument`). dom0
failed closed every time (the unpacker died with SIGPIPE and nothing was received), and the affected cases were run
again until they reached the check they test (`rerun.log`, `retry.log`). H0a's package,
`fedora-obsolete-packages`, provides `libsolv-self-destruct-pkg()`, so dnf5 never keeps it installed; H0b is the
control that dom0 installs what the stand-in serves.

## rpmcanon campaign (harness tier)

A Fedora 41 container on aws (host boot_id `01ef7bf1-d7c3-428f-b267-d98f2b13ad88`, KSM off) with dom0's
rpm 4.20.1-1.fc41 and rpm-sequoia 1.7.0-5.fc41, targets built from qubes-rpm-oxide 7d453a28 with ASan and debug
assertions. Run 1 ran from 02:46:33Z until another session's `podman rmi -f` removed the container at 03:51:09Z, and
run 2 ran from 03:55:30Z to 05:53:15Z on the saved corpora. Both had 8 worker processes (`canon_splice` 4,
`canon_full` 2, `sigpkt` 2), about 24.2 core-hours together. Design and controls: `fuzz-design.md`.

| Target | Run 1 executions (time) | Run 2 executions (time) | Total | cov/ft end of run 1 | cov/ft end of run 2 | Final corpus |
|---|---|---|---|---|---|---|
| `canon_splice` | 529,578,032 (3,875 s) | 1,063,585,351 (7,026 s) | 1,593,163,383 | 1,319 / 2,153 | 1,283 / 2,104 | 289 |
| `canon_full` | 186,311,823 (3,849 s) | 282,181,465 (7,064 s) | 468,493,288 | 1,241 / 2,110 | 1,196 / 2,062 | 290 |
| `sigpkt` | 1,215,062,686 (3,848 s) | 2,510,022,491 (7,061 s) | 3,725,085,177 | 372 / 622 | 372 / 634 | 229 |
| all | 1,930,952,541 | 3,855,789,307 | 5,786,741,848 | | | |

- Crashes, timeouts and out-of-memory: 0 artifacts, `oom/timeout/crash: 0/0/0` in every status line of both runs.
- Oracle (`oracle.py 100000`, 05:54Z): 907 distinct accepted outputs, 0 failures of checks 1 to 3 (rpmkeys on the
  output, the real binary gives the same bytes, the verified header digest). `oracle.py` records the package
  identity (check 4) but doesn't test it, so it was counted separately (`fuzz/triage/`): 901 equal, 6 inputs that
  `rpm -qp` can't read, 0 changed. `variants.py` matched all 907 outputs to their seed: the main header and payload
  are byte-identical in all of them, 8 are identical outputs, and 899 differ only at bytes 50 and 51 of tag 268.
  Those bytes are the hash prefix of the V4 RSA/SHA-256 signature packet (layout parsed in all 8 seeds), which the
  signature doesn't cover.
- Input side, expected direction: 13 accepted inputs fail `rpmkeys -K` because the header digests of the signature
  header are missing (`NOTFOUND`; header signature and payload digest OK), and 6 pass `rpmkeys -K` but `rpm -qp`
  refuses them (`invalid signature tag Filesignaturelength (5091)`). rpmcanon writes the signature header anew.
- Corpus differential (579 inputs): 5 disagreements, all with rpmcanon rejecting and rpmkeys accepting: `padding not
  zeroed` 3, `consecutive entries with tag 268` 1, `header not signed` 1 (only the legacy header+payload signature
  left). Each was read by hand with `rpmkeys -Kv` (`fuzz/triage/`).
- Shipped binary against the build: 1,486 inputs (579 corpus, 907 accepted), 0 differences in verdict or bytes.
- Random differential: 20,000 inputs, 0 accepted by rpmcanon and rejected by rpmkeys on the input or the output,
  3,364 rejected only by rpmcanon (categories in `fuzz-design.md`).

## Hosts and versions

- aws (lab and fuzz host, rebuilt 16 Dec; boot_id `01ef7bf1-d7c3-428f-b267-d98f2b13ad88`, 32 vCPU, KSM off). aws3, aws4
  and e2e1 did not answer ssh.
- perf2bm, stock R4.3.2 bare metal, read-only queries only (installed package list, keys, repository files, dnf5
  configuration, `rpmcanon` checksum): boot_id `2b9452b8-8c8e-474c-81a2-e988c10e27da` at 02:09Z and
  `e9a577f1-113b-43c8-89f9-a1968ce39ff8` at 04:2xZ (rebooted in between by another lane). No lock taken, nothing
  changed.
- Source: qubes-core-agent-linux `main` 573c5c05 and `release4.3` e1cf5585 (v4.3.48); qubes-core-admin-linux `main`
  3cddca7d and `release4.3` 261db2ec (v4.3.26); qubes-core-admin-client `main` e0746d6f and `release4.3` 57a4b6c6
  (v4.3.36); qubes-core-admin `main` fb2b66d8; qubes-rpm-oxide 7d453a28 (0.2.9, the same commit on both branches,
  so the fuzzing covers both); qubes-linux-utils `main` 3272160c; qubes-anaconda-addon `release4.3` d19b7de1.
- Duplicate check: `docs/submissions.md` (tracker 792b1895e, 17 Dec 03:33Z), the JUDGE-QUEUE `items`, `claimed`,
  `done` and `held` dirs, and `GITHUB-SNAPSHOT/INDEX.json` (taken 02:43Z). Related items are listed below under
  "Already reported"; nothing in this lane duplicates one, and nothing new was prepared for submission.

## What was covered and how

| Brief item | Result | Evidence tier |
|---|---|---|
| 1. UpdateVM side (`qubes-download-dom0-updates*.sh`, `qubes.TemplateSearch`, `qubes.TemplateDownload`, `qvm-template-repo-query`, `qubes.repos.*`, proxy) | Nothing there is in the path of a dom0 check; what crosses to dom0 is a qfile transfer, exit codes and filtered text, and for templates the search lines and the download stream. `qubes.repos.*` are dom0 services that no shipped policy lets an UpdateVM call, and no script sets or reads a proxy | source (`main` and `release4.3`) |
| 2a. `Obsoletes:` in signed packages | 0 packages in Fedora 41 (`fedora`, `updates`, `updates-testing`, the full `updates-archive`) or the Qubes R4.3 host and template repositories obsolete anything installed in a stock R4.3.2 dom0; positive control found | repository metadata, rpm's own range comparison |
| 2b. Same-name packages from the other key, both directions | 0 Fedora builds outrank a Qubes-signed package; 0 Qubes builds outrank a Fedora-signed one | repository metadata |
| 2c. Signed but older packages | not installed by `dnf upgrade` or `dnf install` | live (H1, H1b), T2 for templates |
| 2d. Delta RPMs | dom0 never applies one (4 independent reasons); a real delta RPM is rejected by `rpmcanon` (`header not signed`) | source, harness, live (H4) |
| 2e. `qvm-template-postprocess` and `template.conf` | a template package can set only its own TemplateVM's allow-listed features, `virt_mode` (`pvh`/`hvm`) and an empty kernel; nothing for other qubes or global settings | source, live (T4) |
| 3. `rpmcanon` coverage-guided differential campaign | see the fuzzing table | harness |
| 4. End to end through a real UpdateVM path | must-keep-working runs and hostile cases in a private nested lab | live |

Details with file and line references: `covered-clean.md`. Fuzz design and controls: `fuzz-design.md`. How to re-run
everything: `RERUN.md`. Lab bring-up and harness notes: `NOTES.md`.

## Already reported, not repeated

- dom0 trusts every key in its RPM database (on 4.3.26 the devel and community-templates keys from fresh installs):
  EXP-U1-01, QubesOS/qubes-qubes-release#38 (open) and QubesOS/qubes-core-admin-linux#254 (merged on `main` only; R4.3
  still ships 4.3.26).
- The UpdateVM chooses the template repository name and with it the key: H08-01, tracker advisory 25.
- Symlinks inside template packages: EXP-U1b-01, QubesOS/qubes-core-admin-client#546 (open).
- Template download overrun: EXP-U1b-03 (tracker record only).
- Parallel and unsolicited `qubes.ReceiveUpdates` calls on 4.3.26: EXP-U1-02 and #254.

## Non-security notes (tracker only, nothing queued)

- `main`'s progress-reporting path for dom0 updates (`qubes-dom0-update --just-print-progress`, used by the R4.4
  updater) installs through the update agent's libdnf5 code, which sets `excludepkgs = qubes-template-*` only for
  the UpdateVM agent (`vmupdate/agent/source/dnf/dnf5_api.py:68`), unlike the script path. No reachable effect today
  (no template package is in dom0's RPM database or obsoletes an installed package); hardening note only.
- Correction to EXP-U1b's covered-clean: a delta RPM is rejected by rpmcanon at the missing header signature
  (`header not signed`), not in `read_lead()`/`load_immutable()`.
- rpmcanon leaks about 2.6 KB of rpm-sequoia allocations per verified package (LeakSanitizer); it is one process per
  package, so this costs nothing.
- `qvm-template install --skip-start` run as root logs a PermissionError from `qvm-appmenus` (it runs as `user`
  against root's 0700 temp directory). Root-only edge case, not worth a report.

## Not covered

- Builds signed by a trusted key that never reached a repository (Koji), and packages a user installed beyond the
  stock set: the Obsoletes and same-name checks used repository metadata and a stock package list.
- The R4.4 progress-reporting update path on a live system (source only).
- Real hardware: the live runs used a nested QEMU/KVM lab (KSM off at L0); no timing or memory claim is made.
- rpmcanon's `--allow-old-pkgs` accept path with a trusted key: no package signed by a key dom0 trusts lacks a
  payload digest, so the fuzzers reach that path only on the reject side.

## Infrastructure events (for the orchestrator)

- aws has no `/srv/e2e/scripts/lab-capacity.sh` (the directory is empty after the rebuild); capacity was checked by
  hand before each start.
- 03:50:58Z another session ran `podman rmi -f localhost/kbuild-fc41 registry.fedoraproject.org/fedora:41` on aws;
  `-f` also removed this lane's running fuzz container (journal: `container remove ... name=exp-u72-fuzz` 03:51:09Z).
  The campaign resumed from the saved corpora at 03:55:30Z. A shared base image removed with `-f` takes other lanes'
  containers with it.
- Initial setup of a fresh R4.3.2 install stalled at the first boot of the new template in this nested setup
  (grant-table messages in the template's console). Later, 3 of 28 qrexec data connections through the stand-in
  timed out, and one of their logs shows `gnttab: error: mmap failed: Invalid argument`. Both are lab problems,
  recorded in `NOTES.md`.

## Cleanup

The lab was shut down (Xen reached ACPI S5, QEMU exited) and its disk deleted; the stand-in qube was removed before
that and the global UpdateVM set back to sys-firewall (`rpm -V` clean). The file server on aws is stopped. Kept on
aws for the verifier: the verified R4.3.2 ISO and its boot files in `/srv/e2e/EXP-U72/iso` (8.2 GB; delete when
EXP-U72-ver is done).

After the final collection (05:54Z) the fuzz container `exp-u72-fuzz` and its image `localhost/exp-u72-fuzz-base:1`
were removed, and every work directory under `/srv/e2e/EXP-U72` except `iso` was deleted (06:04Z). The lab's install
and boot records, the file server log and the key database were copied to the lane dir first. On aws2 the rpm-oxide
clone and the scratch files are gone. The metadata re-check at 05:01Z ran in a `--rm` container from
`registry.fedoraproject.org/fedora:41`. That image is shared with other lanes, so it stays.

## For publishing (no queue item: there is no finding)

- `proof-for-publish/QubesOS__qubes-core-admin-linux__dom0-update-chain-hostile-updatevm/`: the proof folder with a
  README and `fuzz/README.md` written by Claude Opus 5.5, the dom0 logs, the stand-in scripts, the metadata checks and
  the fuzz harness and results. No binaries; every file name passed `git check-ignore` against the tracker.
- `tracker-notes/dom0-update-chain-hostile-updatevm.md`: the coverage note, suggested place
  `docs/audits/exp-u72-2026-12-17.md` next to the other lane notes. The proof README links the note at that path and
  the note links the proof folder, so a different place needs both links changed.
- Published copies differ from the lane copies in one way: the stock dom0 package list is named
  `stock-dom0-rpmqa.txt` instead of a file name with the lab host's name, and `match.py`, `control.sh` and
  `reverse.py` read it under that name. The metadata checks were run again from the published copies at 05:01Z
  and gave the same results (`RERUN.md`).

## Style check

`style-check --kind issue --repo faycalbaklouti/qubes-os-security-lab` on the final texts, 17 Dec about 06:05Z:

| Text | Result |
|---|---|
| proof `README.md` | 0 FAIL, 0 WARN (1,807 visible words) |
| proof `fuzz/README.md` | 0 FAIL, 0 WARN (1,519 visible words) |
| `tracker-notes/dom0-update-chain-hostile-updatevm.md` | 0 FAIL, 0 WARN (779 visible words) |

No `--title` was given. These are a coverage note and proof pages, not an issue or a PR, so the `[kind:priority]`
title rule doesn't apply and the checker skipped its title checks. The word counts are information only; the proof
pages carry every result on purpose. Earlier runs found FAILs that were fixed in the text, not suppressed: link
definitions after the disclosure line, the dnf5 version read as an IP address (now written as the full package
version), a KSM sentence without its timing or memory context, and model names outside the disclosure. The per-step
model table now sits in a `<details>` fold on the proof page, where AGENTS.md wants that list. `fuzz-design.md` names
lab hosts, so it stays internal and the proof folder has `fuzz/README.md` instead.

## For the verifier (EXP-U72-ver)

- `RERUN.md` says how to run every part again. The verified R4.3.2 ISO and its boot files stay in
  `/srv/e2e/EXP-U72/iso` on aws, and `lab/` holds the install, boot and console scripts.
- Live: `live/e2e-u72.sh` and `live/standin/` are the dom0 script and the stand-in, `live/prep-serve.sh` and
  `live/tplconf/` make the test files, and `live/*.log` are the dom0 logs as captured.
- Fuzzing: `fuzz/` is the harness, and `fuzz-results/` holds the corpora, every accepted input and output, the seeds,
  the served test files, all reports and `random-disagree.tar.gz` (the 3,364 inputs only `rpmkeys` accepted). The
  oracle runs again on `fuzz-results/accepted/` with `oracle.py`.
- Metadata: `obs/` holds the scripts, the reports and the stock dom0 package list.
- Lab records: `lab-records/` holds the install and boot serial logs and the file server log; `fuzz-results/keydb` is
  the key database the harness used (Fedora 41 and Qubes 4.3 release keys). The triage scripts and their inputs are
  in `fuzz/triage/`.

## Model record (from this lane's transcript)

| Step | Model |
|---|---|
| Source review (UpdateVM side, dom0 side, `qvm-template`, `template.conf`, rpm-oxide) | Claude Opus 5.5 (`anthropic/claude-opus-5-5`) |
| Obsoletes, same-name and reverse metadata checks, with their controls | Claude Opus 5.5 |
| Fuzz harness, oracle, campaign and triage | Claude Opus 5.5 |
| Lab bring-up, stand-in UpdateVM, live cases | Claude Opus 5.5 |
| SUMMARY, covered-clean, notes, tracker note, proof README and `fuzz/README.md` | Claude Opus 5.5 |

Measured from `out.jsonl` at 06:05Z: all 521 assistant messages (01:56Z to 06:04Z) came from
`anthropic/claude-opus-5-5`, and no other model appears in the transcript (2,087 model fields), so no refusal fallback
answered any turn. No fix code was written (no finding). The verifier lane EXP-U72-ver (Gemini 4 Neon per the brief) is
from another model family and did none of this work.
