# K1a: end-to-end tests for four submission kits (12 Dec 2026)

All four kits were run end to end on the bare-metal Qubes OS 4.3.2 host (real Xen 4.19.6, dom0 KSM off), before and after the patch, with a normal-use regression check. All four are READY for the orchestrator's clarity review and submission. Nothing was posted.

| Kit | Status | Form / title | What the live run showed |
|---|---|---|---|
| i-1 QubesOS/qubes-app-yubikey | READY | PR only, `[low priority] yk-auth: refuse login when the key cannot be used`, no `Fixes` line | Shipped signed 1.3.1-1.fc41 grants 5 logins with no token (shipped/`abc`/`0xINVALIDHEX` key file, `login-pass` case, invalid NitroKey secret + `00000000`); RPM built from the patch denies all 5; every valid-token case still granted (YubiKey HMAC-SHA1 and NitroKey HOTP incl. counter). `pamtester` against a dedicated PAM service; token qube = throwaway qube with software stand-ins for `ykchalresp`/`nitropy` (no physical token, stated). dom0 restored, `rpm -qa` and `/etc/pam.d` identical. |
| i-4 QubesOS/qubes-app-linux-split-gpg | READY (issue first, patch linked; PR only on request) | qubes-issues `[low priority] split-gpg: a client can make the backend trust any key in its keyring, for all clients` | Between real qubes (vault + 2 clients, real qrexec policy, GnuPG 2.4.9): shipped 2.0.87 and a build of main 7cf7339 give client B `TRUST_ULTIMATE` after client A's `--trusted-key`; patched build refuses it, also from an unpatched client binary. Regression: sign/verify, encrypt/decrypt, `git commit -S`/`verify-commit`, sops 3.13.3 via the wrapper all work; stock sops runs also plant trust, patched don't. Confirmed live: `--update-trustdb`/`--check-trustdb` don't clear it; the tracker's published self-check prints nothing and its clean-up does nothing. Corrected check + clean-up run live: `proof/i-4/tracker-correction.md`. |
| nil0x42/qubes-screenshooter | READY | PR, `[low priority] Don't send the screenshot if border or EXIF stripping fails`, "Refs #3" | Real dom0 Xfce, README install, xwininfo/ImageMagick added and removed with dnf: upstream sends 387x188 images with the "[qube] ..." title bar (and the chosen-vm image with its comment) and says "Screenshot sent"; patched sends nothing and shows why; normal case unchanged (379x160, clipboard `image/png`). dom0 restored. Whole-screen PNGs, two WebM recordings with cursor and logged-input captions. |
| codewhitesec/qubes-keepass | READY | PR, `Find the focused window on Xfce`, "Fixes #10" (whole flow shown on Xfce), no tag | Real dom0 Xfce/xfwm4: upstream gets id `0x0`, nothing happens; patched opens the vault's rofi prompt (KeePassXC 2.8.0 Secret Service, rofi 2.0.0), Return puts the password into the app qube's clipboard via `custom.QubesKeepass` (dom0 "Allowed" notification), cleared after 10 s. i3 not installed in that dom0 (stated; container run with real i3 covers the i3 format). Whole-screen PNGs and a WebM recording. |

## Files (AWS, `/srv/qubes-lab/runs/completion-20261212/K1a-e2e-qubes-kits/`)

- `kits/<kit>/`: `pr.md` (and `issue.md` for i-4) = short summary + full verbatim traces in `<details>`; `pr-summary.md`/`issue-summary.md` (summary only); `traces.md`; `commit-msg.txt`; `patch/*.patch`; `VERDICT.md`; `proof` -> `../../proof/<kit>`.
- `proof/<kit>/`: README.md (environment, versions, exact commands, before/after table), raw logs, scripts, PNGs, WebM videos, `setup-attempts/` (earlier runs with harness mistakes, kept and explained).
- `build/`: RPM build scripts and logs, `mktraces.py` (rebuilds `pr.md`/`issue.md` from summaries + logs), `mkvideo.py` (overlay + WebM), raw frames.

## For the orchestrator

- Placeholders to fill at submission: `<PROOF_URL>` (tracker directory of `proof/<kit>/`), `<IMG_URL:...>` (PNG permalinks), `<VIDEO:<file>.webm>` (replace with the `gh_attach.py` URL, alone in its paragraph), `<PATCH_URL>` (i-4 issue), `<ISSUE>` (i-4 PR, if ever opened).
- Not done here: the independent clarity review required before posting (I could not start a separate reviewer from this lane); the judge's second-model review; tracker edits (proposed text only: `proof/i-4/tracker-correction.md`, and advisory 41's `login-pass` correction is confirmed by Y4 in `proof/i-1/run.log`).
- Binary files (PNG, WebM) must go into the tracker via Git LFS.
- i-4: if a PR is requested later, split the test file into commit 1 and run pylint/black on it first.
- perf2bm: all throwaway qubes (`e2e-k1a-*`), the template clone, the policy file and every dom0 package were removed; dom0 package state verified against the snapshot taken at the start of each run. The lock was shared with many lanes; one other lane installed 24 packages (scrot, ghostscript fonts, etc.) in dom0 at 09:05 outside my transactions.
