# QubesOS/qvm-create-windows-qube#102, revised: install.sh checks the signature of the commit it installs

The qvm-create-windows-qube installer checks the signature of the first commit of the repository, then copies the main
program from the newest commit into dom0. In this test, a clone with an unsigned commit on top of the signed history
passed that check, and the modified program landed in `/usr/bin` of dom0. With the revised pull request, the same clone
stops at the check and nothing reaches dom0. An unmodified clone still installs, with a Fedora 44 template and with a
Debian 13 template.

The revision is one commit on top of `3da35c5`, the tip of `master`. It changes one argument in `install.sh`. Its git
tree is `f339f4f9c6df4af35fefbef0603ef7ad4ade1b9d`, and signing the commit for the push changes its ID, not the tree.

## How it was run

- dom0 is a bare-metal Qubes OS 4.3.2 install on a shared test host, with Xen 4.19.6, kernel 6.18.64 and
  qubes-core-dom0 4.3.53 (`dom0-env.log`). Kernel samepage merging is off in dom0, as every log records.
- Each run started an installer script unchanged, as root in dom0, with a throwaway net qube as its argument. Three
  versions of the script ran: the one on `master`, the revised one, and the revised one with its commit reverted.
  Their sha256 sums start with `2dad6b91`, `af253044` and `2dad6b91`: the reverted file is byte-identical to the one
  on `master`.
- Qubes on this host have no internet. So the template points the clone URL at a local mirror, in its
  `/etc/gitconfig`. One mirror is a bare clone of the GitHub repository, with the tip `3da35c5` signed by Marek. The
  other adds an unsigned commit, `b519776`, that inserts a marker line into the main program. It stands in for a
  compromised or spoofed repository (`make-mirrors.sh`).
- The default template of each run is a clone of the Fedora 44 or Debian 13 template of the host, set through a
  `qubes-prefs` wrapper in `PATH`. Before the runs, the clones got the packages the installer asks for, and git on
  Fedora (`prep-pkgs.sh`). The package step of the installer then succeeds offline.
- The installer refuses to start without the Qubes Windows Tools ISO in dom0, and the host doesn't have it. So each run
  had a private mount namespace, with an empty placeholder at `/usr/lib/qubes/qubes-windows-tools.iso` and an overlay
  on `/usr/bin` that catches the file the installer writes. dom0 kept no file from any run (`run.sh`).

## Results

| Template | Installer | Clone | Signature shown | Exit | Program written to `/usr/bin` |
|---|---|---|---|---|---|
| Fedora 44 | `master` | tampered | Elliot Killick, 30 Nov 2019, first commit | 0 | tampered, sha256 `f54dd83e...`, marker on line 2 |
| Fedora 44 | revised | tampered | none | 1 | none |
| Fedora 44 | revised, commit reverted | tampered | Elliot Killick, 30 Nov 2019 | 0 | tampered, `f54dd83e...` |
| Fedora 44 | revised | unmodified | Marek Marczykowski-Górecki, 11 Dec 2026, on `3da35c5` | 0 | the upstream file, `edda09be...` |
| Debian 13 | revised | unmodified | Marek Marczykowski-Górecki, 11 Dec 2026 | 0 | the upstream file, `edda09be...` |
| Debian 13 | revised | tampered | none | 1 | none |

With the tampered clone, the revised installer stops at the signature check. gpg imports the three keys from
`maintainers.asc`, the unsigned commit carries no signature, and the script exits through its error trap
(`install-fedora-fix-tampered.log`). The resources qube then stays connected to its net qube, as after any failure on
`master`. That is a separate problem, which this change doesn't touch.

## The check on its own

These checks ran outside Qubes OS, on a networked Linux host with git 2.43 and gpg 2.4. Each used a fresh keyring and
the command the installer runs in the resources qube.

- A clone from GitHub through the URL of the installer passes both checks. The old check shows the 2019 signature by
  Elliot Killick, and the new one shows the signature by Marek on `3da35c5` (`verify-cmd-check.log`).
- A tip signed with a throwaway key fails the new check, with "Can't check signature: No public key" and exit 1,
  because `maintainers.asc` doesn't contain that key (`key-cases.log`).
- A merge made in the GitHub web interface fails the same way. The repository has one, `f542537` from June 2023,
  signed with the key GitHub publishes for web-flow commit signing. The 16 most recent commits of `master`, including
  the merge `c8a9cb0` by fepitre, are signed with keys from `maintainers.asc` (`master-signatures.log`).
- A tip that adds the throwaway key to `maintainers.asc` and is signed with it passes the new check, and gpg prints the
  name of the throwaway key. The keys still come from the clone, so the key gpg prints is what a user checks, as the
  prompt of the installer asks (`key-cases.log`).

## Lint

Both shellcheck commands of the CI of the repository give the same result on `master` and on the revision
(`lint.log`). The scripts under `**/*.sh` have no findings. The main program has its two existing SC2317 notes.

## Not covered

- An installation that clones from GitHub itself, because qubes on the test host have no internet. The mirror holds the
  same commits and signatures, and a GitHub clone was checked on its own, as above.
- Creating a Windows qube with the installed program. The revision doesn't change that program, and the installed file
  is byte-identical to the upstream one.
- The installer started by the dom0 user with `sudo`, as the README of the repository describes. All runs used root.

## Files

- `logs/install-<template>-<version>-<clone>.log`: one log for each row of the table. The version is `stock` for
  `master`, `fix` for the revision and `revert` for the revision with its commit reverted.
- `logs/prep-*.log`: the mirror set up in the template for each run.
- `logs/verify-cmd-check.log`, `logs/key-cases.log`, `logs/master-signatures.log`, `logs/lint.log`,
  `logs/make-mirrors.log`, `logs/prep-pkgs.log` and `logs/dom0-env.log`: the other checks and the versions.
- `harness/`: the scripts behind the logs. The published copies name the dom0 working directory
  `/root/e2e/install-sh-test`.

Qube names in the logs are the unique names of this test on a shared host. They name the two template clones, the net
qube, and one resources qube for each run, after its template, version and clone. That resources qube is the one the
installer calls `windows-mgmt` by default. The excerpts in the pull request use role names instead: `windows-mgmt` for
the resources qube and `test-net` for the net qube. They also shorten the long hashes to their first eight characters.

Models used: finding by an unrecorded model, first patch (replaced) by Gemini 4 Neon and Gemini 4 Carbon, first description (replaced) by Gemini 4 Neon, first end-to-end test on 12 Dec by Claude Opus 5.5, kind and priority confirmed by Claude Opus 5.5, this patch, its commit message, the test scripts, the runs and this page by Claude Opus 5.5, review of the plan and the patch by GPT 6.3 Astra, review of the final tree by GPT 6.3 Astra, text of the PR description by Claude Opus 5.5 with two cut reviews and reader checks by GPT 6.3 Astra.

Written with AI assistance: AI models did every step on this page, from the patch to the tests and the text, and no step was done by hand.

<!-- models: QubesOS/qvm-create-windows-qube#102 -->
## Models used for each step of QubesOS/qvm-create-windows-qube#102

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | not recorded (RESUBMIT-ATTRIB attribution.json: finding empty) |
| first version patch replaced | Gemini 4 Neon and Gemini 4 Carbon (head 4f27f290, RESUBMIT-ATTRIB) |
| first version text replaced | Gemini 4 Neon (RESUBMIT-ATTRIB) |
| first live verification 12 dec | Claude Opus 5.5 (lane L7b) |
| kind and priority | Claude Opus 5.5 (SEC-KIND-XFAM, 14 Dec) |
| code | Claude Opus 5.5 (this lane: decision, patch, commit message; transcript all claude-opus-5-5) |
| tests | Claude Opus 5.5 (this lane: harness, six dom0 runs on bare-metal Qubes OS 4.3.2, command-level checks) |
| text | Claude Opus 5.5 through prose_writer.py (PR-102/writer-record.md); cut-only rounds 1 and 2 with reader checks by GPT 6.3 Astra; disclosure sentence, two one-word security-grounds fixes and the restorations after each round by Claude Opus 5.5 (this lane) |
| review | GPT 6.3 Astra: code council rounds 1 (plan), 2 (patch), 3 (shape, ship on tree f339f4f9); one critic per round, actual model gpt-6.3-astra each time, prose council RESUBMIT-V3-qvm-create-windows-qube-PR-102-body: cut and reader rounds, see its SUMMARY.md files |
<!-- /models: QubesOS/qvm-create-windows-qube#102 -->
