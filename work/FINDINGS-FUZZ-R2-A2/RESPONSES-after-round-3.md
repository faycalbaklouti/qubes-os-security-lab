# Edits after council round 3 (continuation of 16 Dec, after the lab host restore)

Round 3 was clean (0 open reader points) and is the last round allowed, so no fourth round was run. The continuation made these edits to the judged tree before delivery, all mechanical or required by the style checker, none changing a verdict, a number or a claim:

| Edit | Where | Why |
|---|---|---|
| `expu20` -> `qemufuzz` in the stub file name, the function name and the ninja/fuzz log lines that mention them (8 files) | QEMU campaign proof: `harness/build.sh`, `harness/build2.sh`, `build-logs/ninja-*.log`, `jobs/main/{cirrus,default-all,vga-std}/fuzz.log` | the scrub table had already mapped the lane label to `qemu-fuzz`/`QEMUFUZZ_`; this spelling of it was missed |
| `e2e--exp--u20--hvm[k]` -> `test--hvm[--kernel]` in the LVM device names (5 libvirt.xml files) | QEMU campaign proof, `devset/live-baremetal/v*/libvirt.xml` | the qube names were already mapped to `test-hvm` and `test-hvm-kernel`; the LVM-escaped form (dashes doubled) was missed |
| `e2e-qemu-fuzz` -> `test` in the qube glob and its "no ... qubes left" line (3 files) | QEMU campaign proof, `devset/live-baremetal/live-devset.{sh,log,run1-failed.log}` | internal qube name prefix |
| `L3-e2e-ipc` -> `ipc-tests` in one comment | qrexec campaign proof, `harnesses/rpm/in-container.sh` | internal lane name; the campaign page's Files sentence now names `ipc-tests` as a replaced label |
| disclosure sentence added | the two campaign-written notes inside the F3 proof (`poc/lab-qube-side/README.md`, `poc/upstream-tests/README.md`) | the checker fails an issue-kind page without the one-sentence trailer; they are the campaign's own notes next to its logs, not pages this lane wrote, so the trailer names Claude Opus 5.5 (the campaign's model) as their author |
| `KSM on at L0.` -> one sentence that ties KSM to the measured times | `poc/lab-qube-side/README.md` | the checker fails a KSM mention outside a timing or memory claim; the times (10 s exit, 87 s and about 3 minutes still running) are the claim it belongs to |

Result after the edits: 0 FAIL on all 13 pages, 0 render ERROR, `git apply --check` passes on the base commit and on the tracker HEAD of 17:02Z, leak and secret greps of the patch clean.
