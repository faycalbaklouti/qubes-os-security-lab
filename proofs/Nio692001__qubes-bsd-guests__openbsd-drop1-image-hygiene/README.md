# OpenBSD template, tester drop 1: small differences between the published source and the image, and leftovers

Three scripts in the image differ from the published source, and the image carries a few leftovers from its build. None of this is a security issue. It is tagged `[bug:low]` and matters for anyone who wants to rebuild the template from the source.

## Setup

| | |
|---|---|
| Package | `qubes-template-openbsd-8-8.0.1-1`, SHA-256 `5feb8e4c...90e2` |
| Root image | `root.img` from that package, full hash below |
| Source | commit `2394eb61` |
| Method | The image was read with The Sleuth Kit as an unprivileged user. It was not mounted and not booted. |

```text
commit   2394eb61fc8ed344264e222c86eb3087f40e5c7c
sha256   e5f351175cbcbf4deb367230a68db8b9a3bfcd712a23c59246c325915bda2fb5  root.img
```

The image comparison ran on an Ubuntu host and does not depend on timing or memory settings such as KSM. One item below was seen live. That was in the first run on Qubes OS 4.3.2 in a KVM virtual machine, with KSM on at the KVM host, and on bare metal, with KSM off.

## How to reproduce

Read the root image with `first-run-inspect-image.sh`, as the [folder of checks that held](../Nio692001__qubes-bsd-guests__openbsd-drop1-checks-that-held/README.md#how-to-reproduce) describes. Its sections "kernels", "image against the published source" and "leftovers" hold the evidence for this page. Then compare each of the three scripts from the image with the same file at the drop 1 tag, for example:

```sh
git -C qubes-bsd-guests show openbsd-drop1:openbsd/agent/base/qubes-setup-network | diff -u - EXTRACT_DIR/usr/local/sbin/qubes-setup-network
```

The net qube script `qubes-xnb-net` is in the same directory. The QubesDB helper `qubesdb.py` is under `/usr/local/lib/qubes-agent`.

## Three scripts differ from the source

All 40 files of the agent package are byte-identical between the source tree and the image, and so are seven more scripts and service files. Two upstream files in the image have the hashes that the source tree pins. Three scripts of the base layer differ. All three are in `openbsd/agent/base/` in the source tree:

- `qubes-setup-network` calls a helper under `/root/qa/bin` in the source. The image copy calls the same helper under `/usr/local/bin`. One comment differs too.
- `qubesdb.py` has the same two paths, in one assignment and one docstring line.
- `qubes-xnb-net` differs in two comment lines.

From [second-run-02-source-against-image.log](logs/second-run-02-source-against-image.log):

```diff
-QDB=/root/qa/bin/qubesdb-read
+QDB=/usr/local/bin/qubesdb-read
```

```diff
-B = '/root/qa/bin/'
+B = '/usr/local/bin/'
```

In a clone of the project, `git grep -n -F /root/qa openbsd-drop1` finds the path only in these two files. So the tree probably has no build step that rewrites it, and a build from the tree would call the helper under `/root/qa/bin`. No rebuild was tested.

## Leftovers in the image

- Two more kernels sit beside the one that boots. `/bsd.xen.prev` was built on 1 December and `/bsd.xen.t13` on 26 November, and the second is executable. `/etc/boot.conf` boots `/bsd.xen`. Together they take about 67 MB.
- `/usr/local/libexec/qubes/qrexec-fork-server` (231,792 bytes) is in the image, and nothing was seen to start it. The agent runs with `--no-fork-server`.
- `/etc/myname` holds a build name, `obsd-img5b`. The template overwrites it from QubesDB at boot, so it shows only in early log lines and in the comment of the SSH host keys.
- The image recipe removes a build-only qrexec service and a helper directory. The file listing of the image still shows both as deleted entries with no content: the service file in `/etc/qubes-rpc` and the helper directory in `/usr/local/libexec`.
- The first line of `/var/mail/root` names an OpenBSD sender. The message itself was not read.

Not found in the image: an SSH host key, a non-empty `authorized_keys` file, or a password hash. Every file name in `/etc/signify` starts with `openbsd-`, and the keys were not compared with OpenBSD's own copies.

## A feature request that reports failure

In the first run the template's log said that its feature request to dom0 had failed:

```text
2026-12-14 11:36:49 qubes.PostInstall failed (rc 129): not committed
qvm-features-request: 'qrexec-client-vm dom0 qubes.FeaturesRequest' failed
2026-12-14 11:41:17 qubes.PostInstall failed (rc 1): not committed
```

dom0 showed the requested features afterwards all the same. On bare metal the same log says `features committed (qubes.PostInstall after 2 s)`, in test 2 of the [bare-metal log](../Nio692001__qubes-bsd-guests__openbsd-drop1-checks-that-held/logs/second-run-04-bare-metal-complete.log). The audit did not look into the difference.

## Statically linked helpers

Three GUI helpers in `/usr/local/libexec/qubes` are static binaries of 2.1, 1.7 and 1.4 MB. OpenBSD's base patches cannot update the library code inside them. That part is in the [base patches folder](../Nio692001__qubes-bsd-guests__openbsd-drop1-base-errata/README.md).

## Tester drop 2

Drop 2 was read from its image and source, and not booted ([drop 2 check](../Nio692001__qubes-bsd-guests__openbsd-drop2-image-check/README.md)). The three scripts are now part of the agent package in the source. 53 files of that package were recovered from the image, and all 53 are identical to the source. The 54th is an empty file in the source, and the image lists it with 0 bytes. No recovered text file under `/etc` or `/usr/local` names the old helper path any more.

These build leftovers remain: the two older kernels, the unused fork server, the deleted helper directory and the build name. A mail file for root is there too, and its contents were not read. The drop 2 log does not show whether the deleted entry in `/etc/qubes-rpc` remains.

## What was not tested

No binary was rebuilt from the source, so the comparison covers scripts and pinned files only. Whether a build from the published tree boots was not tried.

## Files

- [logs/second-run-02-source-against-image.log](logs/second-run-02-source-against-image.log): `diff -u` of the three scripts, source against image.
- [first-run-02-image-inspection.log](../Nio692001__qubes-bsd-guests__openbsd-drop1-base-errata/logs/first-run-02-image-inspection.log), sections "kernels", "image against the published source" and "leftovers". Its script is `first-run-inspect-image.sh` in the [folder of checks that held](../Nio692001__qubes-bsd-guests__openbsd-drop1-checks-that-held/README.md).
- [first-run-12-template.log](../Nio692001__qubes-bsd-guests__openbsd-drop1-checks-that-held/logs/first-run-12-template.log), last lines: the feature request log.

The log in this folder is one section of the second run's file comparison log. Its heading was reworded and one host name replaced. [How the logs were prepared](../Nio692001__qubes-bsd-guests__openbsd-drop1-checks-that-held/README.md#how-the-logs-were-prepared) lists every change.

Models used: finding by Claude Fable 5.2, verification by Gemini 4 Neon, drop 2 check by Claude Fable 5.1 and Claude Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5, text by Claude Fable 5.2 and Claude Opus 5.5.
