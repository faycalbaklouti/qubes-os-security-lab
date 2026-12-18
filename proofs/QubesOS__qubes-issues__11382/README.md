# qubes-issues#11382: Anti Evil Maid label check, simulated in a container

Anti Evil Maid accepts a USB stick label that leads out of its own directory, and sealing then mounts the stick over a system directory ([QubesOS/qubes-issues#11382](https://github.com/QubesOS/qubes-issues/issues/11382)). With the label `aem/../../../lib` the mount lands on `/usr/lib`. This harness shows it with the real anti-evil-maid scripts, lsblk from util-linux 2.40.4 and a loop device, in a container. There was no TPM boot and no dom0.

As of 18 December 2026 the issue and its fix, [QubesOS/qubes-antievilmaid#49](https://github.com/QubesOS/qubes-antievilmaid/pull/49), are open. A revised branch of #49 was tested end to end on 16 December, in a VM with a TPM 2.0 from swtpm ([record](../QubesOS__qubes-antievilmaid__49-rework/README.md)).

## Result

With the stock scripts and the label `aem/../../../lib`, the seal step mounts the stick on `/usr/lib`:

```text
lsblk from util-linux 2.40.4
lsblk label: [aem/../../../lib]
upstream prefix check: PASS (label accepted)
seal:65 wrote /var/lib/secret.fre
seal:71 TPM_DIR/LABEL -> /var/lib/lib
seal:105 mounted on: /usr/lib
new process sees: planted by evil maid
```

Upstream accepts all eight test labels. Both patch versions, v1 and v2, refuse three:

| Label | v1 and v2 |
|---|---|
| `aem`, `aem.rm=1`, `aem-usb2`, `aemABCDEFGHIJKLM`, `aem..` | accepted |
| `aem/../../../lib`, `aem/../x`, `aem x` | refused |

Both versions change two more checks. Upstream gives a new suffix `C` slot 0 although slots 0 and 1 are taken, and v1 and v2 give it slot 2. Upstream has no symlink check, and v1 and v2 detected the link in 20 of 20 runs. `bash -n` passes for all three.

The host's lsblk 2.39.3 reads the same label from a loop device: `[aem/../../../lib]`.

## Files

The files are unchanged copies from the test run. Only lab host names, addresses and instance IDs would have been replaced.

- [`aem-label-mount-prefix.log`](aem-label-mount-prefix.log), 323 bytes: the stock scripts with the label `aem/../../../lib`
- [`aem-patch-checks.log`](aem-patch-checks.log), 1241 bytes: the label, slot and symlink checks of upstream and both patch versions
- [`aem-lsblk-host.log`](aem-lsblk-host.log), 60 bytes: the label as lsblk on the host reads it

Written with AI assistance: AI agents ran these tests, Claude Opus 5.5 rewrote this page on 18 December 2026 and GPT 6.3 Astra reviewed the rewrite, with nothing checked by hand.
