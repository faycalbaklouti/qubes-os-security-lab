tag: [bug:mid]
covers: QubesOS/qubes-linux-kernel#1438
Who and what: no attacker. In every report the trigger is the qube's own normal qrexec traffic (qrexec-client-v in the forum and 7.3.9 traces), freeing grants a peer still maps.
Boundary: none crossed. A peer that keeps a grant mapped can at most force the deferred path. It can't time the few-instruction window, and a crash of its own qrexec or vchan partner is a denial of service a peer can already cause, so this isn't a sec item under the Qubes threat model.
Shown: a false-alarm WARN in gnttab_handle_deferred(). security-misc's kernel.warn_limit=1 turns it into a panic of Whonix and Kicksecure qubes, while Debian and Fedora qubes only log it. The lane reproduced it on bare metal (7.3.9-1 warned in 5 of 5 one-minute runs, 6.18.66-2 in 10 of 10, the PR build in 0 of 5). That reproducer uses a dom0 CPU cap, and stock load never warned in 45 minutes.
Precondition: any Whonix or Kicksecure qube, which Qubes ships by default, on kernels since 6.5, including current 6.18 and 7.3 builds. It's rare per qube: after hours or days of uptime, with no special use.
Reports: two independent forum users with 4 crashes from June to September (6.18.31, 6.18.40), plus the 17 December 7.3.9 report. ben-grande raised it with the Whonix developers.
Why not low: users have reported it, it's in a default-installed configuration, and the qube dies without warning, taking unsaved disposable work and Tor sessions with it. That matches P: default, not a cosmetic or code-analysis-only bug.
Why not high: it's intermittent, nothing outside the crashed qube is lost or corrupted, there's no security impact, and dropping kernel.warn_limit is a workaround. Nothing here is a release blocker or major breakage.
No maintainer label on the PR (snapshot 2026-12-17T22:18:44Z); no qubes-issues issue is linked or found, so only the PR carries the tag. The current [bug:mid] stays.
