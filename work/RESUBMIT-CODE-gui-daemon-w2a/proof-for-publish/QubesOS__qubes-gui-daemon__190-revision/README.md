# qubes-gui-daemon#190, revision: pasting a large image into a qube

Pasting a large image into a qube can make all of that qube's windows disappear. On `main`, the GUI daemon of the target qube exits when the image has more than 10,000,000 bytes of RGBA. With the revision (commit `87e1d5c1`, one `#define`) the image arrives, and the daemon keeps running.

| Paste with Ctrl+Shift+V into the target qube | `main` (4d8c2519) | this branch (87e1d5c1) | `main` again |
|---|---|---|---|
| 2560x1600 image, 16,384,000 bytes | daemon exits, window gone | image arrives, 2560x1600 | daemon exits, window gone |
| 3840x2160 image, 33,177,600 bytes | not run | image arrives, 3840x2160 | not run |
| 400x300 image and a short text | not run | both arrive | not run |

When the daemon exits, its log ends with `double_buffer_append: req_size=16384000` and an error about the missing `xmessage`. dom0 has no `xmessage`, so the user sees no message. Only the windows go away.

## How it was run

1. The dom0 RPMs were built from `rpm_spec/gui-daemon.spec.in` in a Fedora 41 container with the Qubes R4.3 repositories. The container has `qubes-gui-common-devel` 4.4.0, which brings protocol 1.9. One set comes from `main` 4d8c2519, one from this branch 87e1d5c1.
2. Two throwaway qubes, called source and target here, ran on a clone of the Fedora 44 template without network. The clone has `qubes-gui-agent` 4.4.2 from qubes-gui-agent-linux `main` 2ff799ab, because the image clipboard needs protocol 1.9 on both sides.
3. Each set was installed with `rpm -Uvh` over the official 4.3.20 packages, and both qubes were restarted. Then the [test program of the earlier proof](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/861a261fe161579ce8caa6930ed5ee6cac2d85a5/proofs/QubesOS__qubes-gui-daemon__190/l2e_clip.py) owned an image in the source qube. `xdotool` pressed Ctrl+Shift+C on its window and Ctrl+Shift+V on the window of the same program in the target qube.
4. Each step waited for its result: the window on screen, the image in the dom0 clipboard, then either the end of the daemon or the image in the target qube.
5. At the end the official 4.3.20 RPMs went back (the header hashes match), and `rpm -V` was clean.

The full console output is in [traces.md](traces.md).

## Environment

Qubes OS 4.3.2 in a KVM virtual machine, with Xen 4.19.6 and the dom0 kernel `6.18.64-1.qubes.fc41`. The other dom0 packages were not re-checked against `current` and `security-testing` for this run.

Other tests shared the dom0 screen, so this page has no screenshots. The [earlier proof](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/861a261fe161579ce8caa6930ed5ee6cac2d85a5/proofs/QubesOS__qubes-gui-daemon__190/README.md) shows the same paste on bare metal in full-screen screenshots, with the merge base and with the first head of the PR.

## Not covered

Images between 33 MB and the 64 MiB maximum, because the default `max_clipboard_image_size` is 32 MiB. A target qube that stops reading the vchan.

Models used: patch by Claude Opus 5.5, test runs by Claude Opus 5.5, text by Claude Opus 5.5.
