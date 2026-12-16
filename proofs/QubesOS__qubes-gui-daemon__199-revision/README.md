# qubes-gui-daemon#199: qube windows on an X server that can't open privcmd

With `main`, an X server that can't open `/dev/xen/privcmd` shows no qube windows. `shmoverride.so` turns itself off and `qubes-guid` exits. With the change, the override stays active for grant references, which need only `/dev/xen/gntdev`, and the qube's window is shown. Only MFN requests fail, with EINVAL. A default install isn't affected, because privcmd is open to the `qubes` group today. An interface qube whose X server has no privcmd access would be in this situation once privcmd is made root-only, as QubesOS/qubes-issues#9717 proposes.

The change is in https://github.com/QubesOS/qubes-gui-daemon/pull/199. Its commit is `c7ffe6dabef357deacb2e8c7f51cbba9716e4148`, with tree `245befb58f4fb415eacfd8cf6a711fba9ff1785a`, on `main` 4d8c2519. It changes one file, with 11 insertions and 2 deletions.

## Result on real hardware

A nested X server (`Xephyr :18`) with the override preloaded runs as the desktop user, in a mount namespace where privcmd gives EACCES. `qubes-guid` for a throwaway qube runs on it, and the qube opens an xterm.

| Build installed in dom0 | shmoverride | `qubes-guid` |
|---|---|---|
| `main` 4d8c2519 | `shmoverride xc_interface_open: Permission denied`, `shmoverride: running without override` | exits: `Missing /var/run/qubes/shm.id.18; run X with preloaded shmoverride` |
| the change | `shmoverride xc_interface_open (MFN mappings disabled): Permission denied`, `shmoverride: running with shm file /var/run/qubes/shm.id.18` | running, the qube's xterm is shown |
| `main` again | `running without override` | exits, as above |

| `main`: the nested X server stays black | The change: the qube's xterm in the nested X server |
|---|---|
| ![main](screens/main-no-privcmd.png) | ![the change](screens/change-no-privcmd.png) |

Further checks in the same run:

- MFN request: a probe program ([`kit/mfnprobe.c`](kit/mfnprobe.c)) preloads the installed library in the same namespace, writes an MFN request and maps gntdev. With the change it gets `RESULT MFN request: MAP_FAILED, errno 22 (Invalid argument)`. With `main` the override isn't active there at all (`RESULT no /var/run/qubes/shm.id.19`).
- With privcmd accessible, the change shows the qube's window as before ([`screens/change-privcmd.png`](screens/change-privcmd.png)). That window uses grant references, so the check maps no MFN.
- With gntdev replaced by an inaccessible file, the X server still starts on all three builds and the override turns itself off (`/dev/xen/gntdev is not a character special file`, `running without override`).
- Each time, the X server mapped the installed library (`mapped shmoverride.so: inode ...; installed file: inode ...` with the same number).

The whole run is in [`logs/t199w.log`](logs/t199w.log), with the X server, `qubes-guid` and probe logs of each case beside it.

## Which code ran

The run (15 Dec 2026, 13:50 UTC) installed the RPMs `qubes-gui-daemon-4.4.0-1.w2b199`. They were built at 13:29:51 UTC from commit `681f5f3a` (tree `6b6f4e38`), which differs from the commit above only in the wording of one comment line. Its `shmoverride.so` (sha256 `a50d3d842b890c83`, the file the log shows) and the `shmoverride.so` of an RPM built from the commit above have identical code sections. The RPM was built with `rpmbuild` from `rpm_spec/gui-daemon.spec.in`, gcc 14.3.1-4.fc41 ([`build/rpm-sections.txt`](build/rpm-sections.txt)):

| `shmoverride.so` section | tested RPM | RPM of the commit above | RPM of `main` |
|---|---|---|---|
| `.text` | `8e9f181c7f74c0df` | `8e9f181c7f74c0df` | `adc0cdd1fd8961bc` |
| `.rodata` | `9b23f581d12f5e42` | `9b23f581d12f5e42` | `8630f3dc3104b9a1` |
| `.data` | `12a3ae445661ce5d` | `12a3ae445661ce5d` | `12a3ae445661ce5d` |

## Build and repository checks

For `main` and for the commit above, built in the Qubes `host-fc41` CI image with the spec's build dependencies and the `qubes-gui-common` headers of f8237f66 ([`build/check.log`](build/check.log), script [`build/check.sh`](build/check.sh)):

- `make all BACKEND_VMM=xen`: 12 compiler calls with `-Werror`, 0 warnings.
- CI's `black -l80 ... --check qubesguidaemon`: 4 files unchanged.
- The Python unit tests (`qubesguidaemon/tests`, with qubes-core-admin fb2b66d8): 9 tests, OK.

## Out of tree: the stub test

The first version of this PR carried a C test with stubbed Xen libraries ([`kit/test-shmoverride.c`](kit/test-shmoverride.c)). It isn't part of the PR. Run against each tree ([`build/stubtest.log`](build/stubtest.log)):

| Case | `main` | the commit above |
|---|---|---|
| privcmd available | PASS | PASS |
| privcmd denied | FAIL (`shm_args != NULL`) | PASS |
| `shm.id` locked by another process | FAIL | FAIL (`xc_close_calls == 1`) |

The `locked` case tests a separate defect in the cleanup path, which this change leaves alone.

## Environment

Qubes OS 4.3.2 on real hardware, dom0 kernel 6.18.66-2.qubes.fc41, Xen 4.19.6. Installed before and after the test: qubes-gui-daemon 4.3.20-1.fc41 and its subpackages. The recorded set was installed again at the end (header SHA-256 match, `rpm -V` clean). The throwaway qube used the fedora-44-xfce template and was removed afterwards.

## Not covered

- A real interface qube (sys-gui) with a root-only privcmd.
- dom0's own running X server with the new library: it keeps the library it loaded at boot.
- A successful MFN mapping on hardware. With privcmd, `mmap_mfns()` runs as on `main`, and the stub test's `privcmd` case maps one, but the run had no client that sends MFN requests for a real guest page.
- `qubes-guid` on the real `:0` session: in that dom0 session `qvm-start-daemon` started no daemon, so that step didn't run.

## Files

- `logs/`: the run log and the logs of each case. `screens/`: full dom0 screen captures (1024x768).
- `kit/`: the scripts of the run, the RPM build and the probe. The run starts with [`kit/t199w.sh`](kit/t199w.sh).
- `build/`: this page's build, section and stub-test logs. `build-w2b/`: the build checks that came with the tested RPMs.

Written with AI assistance: the AI ran the test, the builds and the comparisons, looked at the screenshots and wrote this page, and no step was checked by hand.

<!-- models: QubesOS/qubes-gui-daemon#199 -->
## Models used for each step of QubesOS/qubes-gui-daemon#199

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | unknown (RESUBMIT-ATTRIB/DEEP-ATTRIB: found in the 9-12 Dec expansion passes; no session identified) |
| verification | Claude Opus 5.5: hardware run of 15 Dec by lane RESUBMIT-CODE-gui-daemon-w2b (reused; its transcript ran on lanes4 and is not readable), and in this lane (RESUBMIT-V3-gui-daemon-3): builds, RPM code-section comparison proving that run executed this commit's code, the out-of-tree stub test. First version: lane L2-e2e-gui, Claude Opus 5.5 (12 Dec) |
| code | Claude Opus 5.5 (original commit 5d74d55e, session ses_d9bde008affensCqD4iPDaDY5I; this revision written again in lane RESUBMIT-V3-gui-daemon-3, transcript /srv/lanes/RESUBMIT-V3-gui-daemon-3/out.jsonl on aws2) |
| review | 12 Dec body edit: judge JQ3-L2a, Claude Opus 5.5, 15 Dec council of lane w2b: GPT 6.3 Astra, Gemini 4 Neon (superseded), 16 Dec council of this lane: GPT 6.3 Astra (plan round 1, patch round 2, shape round 3 'ship' on tree 245befb5, cut-only prose round 1) |
| text | Claude Opus 5.5 (prose_writer.py, clean context, model=claude-opus-5-5); disclosure sentence by Claude Opus 5.5 (this lane); cut-only round GPT 6.3 Astra |
| kind judgement | bug:low kept by Claude Opus 5.5 (this lane); GPT 6.3 Astra agreed in plan round 1 and patch round 2 (no security boundary violation demonstrated) |
<!-- /models: QubesOS/qubes-gui-daemon#199 -->
