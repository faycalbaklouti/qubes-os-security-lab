# Tracker notes from lane RESUBMIT-V3-core-agent-linux-2 (16 Dec 2026)

Not part of the PRs; nothing queued. Written by Claude Opus 5.5.

## Lab tooling: a bad qrexec policy file breaks policy evaluation for the whole host

A single invalid line in any file under /etc/qubes/policy.d makes qrexec-policy-daemon refuse every call on the host
until the file is fixed ("error loading policy ... contains invalid characters"). Lanes that write temporary policy
files on the shared bare-metal hosts should parse them first, for example with `qrexec.policy.parser.StringPolicy`
in dom0, and only then move them into place.

## Shared dom0 display on perf2bm

Windows that other runs leave open (a qrexec prompt, a VM window) stay on top and hide dialogs in later screenshots,
even under LOCK.display. A lane that takes LOCK.display could note in SWAP.log which windows were already open.

## qubes-setup-dnat-to-ns ignores its `dns` argument

Still true on main 573c5c05 (noted by lane w2b); #711 doesn't change it.
