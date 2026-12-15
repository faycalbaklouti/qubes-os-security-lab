# Facts for BawdyAnarchist/quBSD#13 (checked 15 Dec 2026)

Live thread (GitHub snapshot 2026-12-15T13:08Z): title "Jail-controlled /compat names and master.passwd shell reach host-root eval, plus stuck modifier paste gate in xephyr-xclip [sec:high]"; body lists six problems found at 7e92efc plus folds from our v2 patch harness; one comment (ours, 12 Dec 16:28Z: status table at ff1a077 and a question about host-side chflags through rootjail symlinks). No maintainer comment. Linked PR #14 open, 0 comments, 0 reviews.

Queued title change: JUDGE-QUEUE item PRIORITY-REJUDGE-20261215-BawdyAnarchist-quBSD-13 (title-only, 15 Dec 11:55Z) sets "Jailed apps can read the clipboard via xephyr-xclip without a paste [sec:low]"; its lane says the body rework is left to this lane and that the body plus our 12 Dec comment keep the record of all six items.

main = 54b18b3 (2026-12-14). Item states on main:
1. master.passwd shell to host-root eval: fixed b934f99 and ead4e21 (12 Dec).
2. /compat names to host-root eval: fixed ff1a077; d2f7fdf (12 Dec 17:08 UTC, "Disallow symlinks in the chflags query") skips a symlinked /compat and symlinked names. The native-path loop in compose_flags_commands (usr/local/libexec/qubsd/exec.poststart lines 33-37) still runs chflags -fR schg on $R_MNT/<dir> with no symlink check, so a rootjail that replaces /usr/local with an absolute symlink still gets host directories flagged (shown on ff1a077, proof 05c121f section 3; the loop is unchanged in 54b18b3).
3. xephyr-xclip: c_code/xephyr-xclip.c lines 771 and 773 set ctrl_dn and shift_dn to 1 on XI_RawKeyRelease (read on 54b18b3). PR #14 sets them to 0.
4. host xrdb read the jail's ~/.Xresources: fixed 2f23ecd.
5. exec.created wrote resolvconf.conf from the host: fixed e1a07c9.
6. usr/local/lib/qubsd/ops.sh lines 63 and 65: mount -o rw (ufs, ext2fs) without nosuid,noexec: unchanged.

Item 3 grounds:
- Attacker: an app in an untrusted jail (an X client of that jail's Xephyr nest). It controls when it asks its own display for CLIPBOARD.
- Boundary: clipboard data copied in another jail's nest reaches it although the user never pasted (the paste gate is what separates the nests' clipboards).
- Precondition: the optional xephyr-xclip daemon runs (the installer installs the xclip package but builds neither daemon, and the xephyr-xclip.c header says to add it to xinitrc by hand); Ctrl or Shift was pressed and released once since the daemon started; the user then types a plain v or Insert into the jail's window; the request comes within the gate window (PASTE_XI_MS, 50 ms, per PR #14).
- Shown: FreeBSD 14.5-RELEASE-p5, Xvfb as host display with bspwm, two Xephyr nests (:11, :12), xdotool, 3 runs per case: "Ctrl pressed and released, then plain v" and "Shift pressed and released, then plain Insert" were served on ff1a077 and denied with the fix; plain v with Ctrl never pressed was denied on both. Not a real Xorg session with jailed apps. Proof: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/05c121f10b0fbd61e8dc7a9573707b7250bbc657/proofs/BawdyAnarchist__quBSD__14-rebase-ff1a077/README.md

Project terms: the README says jails (appjails, rootjails, dispjails); "cell" appears only in code comments.

Added 15 Dec 14:55Z from the code lane's fact list (RESUBMIT-CODE-BawdyAnarchist-quBSD/PR-14/FACTS.md) and re-checked on 54b18b3:
- Copy lease: COPY_LEASE_MS is 20 and the lease check multiplies by 1000 (c_code/xephyr-xclip.c lines 70 and 169), so a copy can be served for 20 seconds; after that the daemon clears it. The spec (c_code/xephyr-xclip-spec.md, TTL item) says 10 seconds.
- The paste check serves only the focused nest (line 791: g_clip.focused != g_clip.owned denies).
- A Ctrl+C copy is itself a Ctrl press, so after the first copy of the session the flag is stuck.
- The spec's "Isolation by Design" item (c_code/xephyr-xclip-spec.md, line 123 on 54b18b3): "The combination of focus-tracking and host-side key press validation prevents a malicious (but focused) jail from stealing clipboard data without a legitimate, user-initiated paste action." Permalink: https://github.com/BawdyAnarchist/quBSD/blob/54b18b3e43da411257cf0e02630ec0b2e6949cee/c_code/xephyr-xclip-spec.md?plain=1#L123
- #14's body will be rewritten by the code lane's prose step with a 3-row table plus a fold for the other rows, so the issue should say "#14 has the test results", not "the full test table".
