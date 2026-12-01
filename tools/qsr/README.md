# qsr: Qubes security review harness

`qsr-review` asks two AI model families to look for security defects in one Qubes repository, then gives each finding to the other family to disprove. A finding counts only when the other family confirms it inside the Qubes threat model. Static analyzers run first, and their output goes to both reviewers as hints.

- **Claude lane:** Claude Code (`claude -p`) with Claude Fable 5.2 at maximum effort. Its answer must match a JSON Schema, which Claude Code checks.
- **Gemini lane:** Gemini CLI (`gemini -p`) with Gemini 4 Carbon.
- **Analyzers:** semgrep (`p/default`), cppcheck, flawfinder, bandit and shellcheck, chosen by file type. CodeQL and scan-build are installed for manual use.
- **Rules:** both lanes get the same rules file, [`etc/qubes-review.md`](etc/qubes-review.md). It sets out the Qubes threat model (dom0 trusted, every other qube may be compromised, no root boundary inside a qube, denial of service not counted), where attacker data enters, the bug classes to look for, and how to report.

It reuses the model access of an omo installation: the same keys, through omo's local model gateway. Nothing in this folder contains a key.

## How a review runs

1. `qsr-review` turns the requested revisions into commit ids and lists the files in scope.
2. The analyzers run on a copy of the tree.
3. Both lanes review at the same time. Each works in its own copy of the tree, made with `git archive`, so it cannot read later fixes from the git history. Each may build and run small tests in a `.qsr-scratch` folder.
4. Every finding goes to the other lane, with the instruction to disprove it.
5. A reviewer call that fails, or returns no valid answer, is tried once more in the same tree. The output of each failed attempt is kept as `<call>.attemptN.raw.txt`.
6. `REPORT.md` lists the findings both families accept first, then the rejected ones with the reason, then the defects a finder itself placed outside the threat model (these are not cross-checked), then each lane's summary. The run folder also keeps every prompt answer (`*.raw.txt`), the parsed answers (`*.json`) and `checked.json`.

The report is a list of leads. Nothing in it was run on a live Qubes system.

## Isolation

- Each lane runs as its own unprivileged user (`qsr-claude`, `qsr-gemini`) with no sudo rights. Each user can read only its own key file (`~/.config/qsr/gateway.env`, mode 0600).
- Both lanes run inside the network namespace `qsr`, which has only a loopback interface. Inside it, `127.0.0.1:4001` is the model gateway and no other network host is reachable (no internet, no lab VM). The lab VM's console and QMP sockets are blocked by filesystem permissions (`0750`, owned by the lab account). World-accessible local Unix sockets (such as the host's D-Bus system bus) are not blocked by a network namespace.
- A lane can write to its own tree copy, its own home directory, and world-writable directories such as `/tmp`. It can read other world-readable files on the lab host, like any local user; a secret scan confirmed 0 files readable by a lane user hold AWS, GitHub, or other provider keys besides its own `gateway.env`.
- Claude Code's web tools are denied in its settings. Gemini runs with `--approval-mode yolo` inside the same sandbox.

## Setup

Install this folder at `/srv/qubes-lab/harness` on the lab host (the scripts and driver use that path, and look up short repository names under `/srv/qubes-lab/repos`), then run:

```bash
bash bin/setup.sh
```

This installs Node.js (checksum-checked), Claude Code, Gemini CLI, the analyzers (with `uv`), CodeQL, the two lane users, the network namespace and the `qsr-review` driver. Run it again after a reboot: the namespace does not survive one.

### Credentials

On the omo machine, with `QSR_HOST=user@labhost` and `QSR_SSH_KEY=<key path>` set:

```bash
bash qsr-keys.sh      # gives each lane user only its own key from omo's auth.json, over standard input
bash qsr-tunnel.sh    # keeps an SSH tunnel from the lab host to omo's local gateway; leave it running
```

Then, on the lab host, connect the namespace to the tunnel:

```bash
bin/qsr-shim
```

## Use

```bash
bin/qsr-review qubes-linux-utils --focus qrexec-lib/unpack.c --focus qrexec-lib/ioall.c
bin/qsr-review qubes-core-qrexec --rev v4.4.2 --focus daemon/
bin/qsr-review qubes-core-agent-linux --base origin/main --rev fix/security-hardening   # review a patch series
```

Each run writes to `runs/<time>-<repo>-<commit>/`. One reviewer call is limited to `--minutes` (default 40), and a failed call is tried once more. Leave `qsr-tunnel.sh` running for the whole review: if the tunnel drops mid-run, the affected lane fails and is recorded as failed in `REPORT.md`, never as clean. Without `--rev`, the review covers the upstream default branch, fetched first. That is the `upstream` remote when the lab clone has one, because its `origin` may be a fork.

## Calibration and trial run

The harness was calibrated on Split-GPG v2.0.87 (`src/multiplex.c`), where upstream fixed an out-of-bounds stack write on 30 November 2026 (commit `9502b1c`), and tried on `qubes-linux-utils` (`qrexec-lib/unpack.c`). Both results are in [`CALIBRATION.md`](CALIBRATION.md).
