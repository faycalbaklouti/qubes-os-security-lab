# arkenoi/qubes-dispvm-fetch#2: end-to-end proof

A compromised disposable can add files to the output directory in dom0 during a `--file` download. With `--sha256`, the stock tool still prints "SHA-256 verified in dom0". With this branch, dom0 rejects such a transfer and nothing reaches the output directory. A clean download, a git clone and an auto-detected clone still work.

## What was tested

| Version | Source | sha256 of the script |
|---|---|---|
| Stock | `main` at `1cb87db` | `222ce524cebe534ec92dd0156312a6117685a21269086e0ec43bb0a9b7f4d068` |
| This branch | tree `d2ac77f30d51b2c9611f2bc7cc6e4fbf95863fed`: "Accept only the requested file in --file mode", then "Test --file downloads with an extra or renamed file" | `f74af72e518ca8f8299f53e5fd0ae0186062b1e6433a7c0cc708f1209aa57bb0` |
| Fix reverted | this branch with the fix commit reverted | `222ce524...`, the stock file |

## Setup

The test machine runs Qubes OS 4.3.2 on bare metal:

| Component | Version |
|---|---|
| Xen | 4.19.6 |
| dom0 kernel | 6.18.66-2.qubes.fc41 |
| `qubes-core-dom0` | 4.3.53 |
| `python3-qubesadmin` | 4.3.36 |
| `qubes-core-qrexec-dom0` | 4.3.15 |

KSM was off, and no result here depends on timing or memory.

The tool ran as the dom0 user, since it refuses root. Each run started a real unnamed disposable. The test qubes have no internet access, so the disposables fetched over plain HTTP from a server qube, with `--allow-http`.

The qubes are based on a copy of the stock Fedora 44 template with git added. The stock template itself was not changed.

| Qube | Role |
|---|---|
| `server` | net qube of both disposable templates; serves `artifact.txt` and a git repository over smart HTTP |
| `dvm-clean` | clean disposable template |
| `dvm-compromised` | compromised disposable template: a `curl` wrapper runs the real `curl`, then writes `planted-extra.txt` next to the download |
| `fedora-44-git` | the template copy with git |

The tool treats everything from the disposable as untrusted, so any code running in a compromised disposable can send the same tar stream. The wrapper is the simplest way to make one.

## Results

From `run.log`, with the compromised disposable and the hash of `artifact.txt`:

| Run | Output | Exit | Files in the output directory |
|---|---|---|---|
| Stock | `SHA-256 verified in dom0`, `received 2 file(s), 79 bytes` | 0 | `artifact.txt`, `planted-extra.txt` |
| This branch | `REJECTED: unexpected archive entry in --file mode: planted-extra.txt` | 1 | none |
| Fix reverted | `SHA-256 verified in dom0`, `received 2 file(s), 79 bytes` | 0 | `artifact.txt`, `planted-extra.txt` |

Normal use with this branch and the clean disposable, all with exit 0:

| Must keep working | Result |
|---|---|
| download with `--sha256` | verified, 1 file, the same hash as on the server |
| `--git` clone | `README.md` and `src/main.c` |
| clone by auto-detection, URL without `.git` | `git repository detected, cloning`, the same two files |
| disposables left after the six runs | none |

## The repository's test suite

From `suite-arms.log`. The suite ran as an unprivileged user, since the tool refuses root.

| Arm | Result |
|---|---|
| A: the test commit on `main` | 26 of 28 pass; `download-extra` and `download-renamed` are accepted |
| B: this branch | 28 of 28 pass |
| C: this branch with the fix reverted | 26 of 28 pass; the same two cases fail |
| D: the fix commit alone | 25 of 25 pass |

## Not covered

- Public HTTPS remotes, since the test qubes have no internet access.
- Disposable templates other than Fedora 44.

## Files

The test machine is shared, so the qubes had unique names there. Every file here uses the role names above instead, also where a script builds a name, and the paths of the run are shortened the same way. Stage 1 leaves out two lines that recorded the host for its own log. The suite log shortens checkout paths to `<checkout>/...`.

- `run.log`: the six end-to-end runs, with versions and file hashes.
- `setup-1-qubes.sh`, `setup-2-template-and-server.sh` and `runs.sh`: the scripts, run in dom0 as root.
- `suite-arms.log`: the four suite arms.

The proof of the PR's first version, head `76afb78` of 12 Dec, is in `proofs/arkenoi__qubes-dispvm-fetch__2/`.

Written with AI assistance: AI models ran every test on this page and wrote it, without a manual re-run.
