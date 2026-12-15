# PLAN: report EXP-U37-04 to SecureDrop Workstation

Lane EXP-U37-04-FABLE, 15 Dec 2026. Writer: the lane model (writer gate: Fable 5.2 unavailable, lane runs on Claude Opus 5.5; recorded per step in SUMMARY.md).

## The finding (facts from the finder, verifier and cross-family lanes)

`files/securedrop-usb-attach.py` (dom0 user service `securedrop-usb-attach`) reacts to every USB device that appears in `sys-usb`. In `on_usb_added()` it looks at the device's interface classes and, if any one of them is mass storage, attaches the whole device to `sd-devices` (any printer interface: `sd-printers`), with no prompt. A composite device that has a storage interface and a keyboard interface therefore has its keyboard attached to `sd-devices` too. That skips the Qubes default, where USB keyboards stay in `sys-usb` and only reach dom0 through the `qubes.InputKeyboard` proxy, which is denied by default. It also skips SecureDrop's own category filter. Inside `sd-devices` the keyboard reaches the login console on tty1, where `user` has no password and passwordless sudo, so typed input runs as root in `sd-devices`.

Kind and priority: `[sec:mid]`, first line of `EXP-U37-04-KIND/KIND.md` (review by another model family).

## Channel

`SECURITY.md` of freedomofpress/securedrop-workstation asks for security reports by mail to security@freedom.press (GPG key 734F6E707434ECA6C007E1AE82BD6C9616DABB79 optional) and not as public issues. So the item is a mail, sent by the mail judge. Our research is public from the start (user rule), so the mail says the finding and proof are already public and links the proof page. The mail is plain text; encryption is optional per their policy and adds little because the content is public.

## Options for the council

A. Mail only, with the fix described in words (leaning). `on_usb_added()` owns the decision, so the fix belongs there: attach to `sd-devices` only when every interface of the device is mass storage, to `sd-printers` only when every interface is a printer, and leave everything else in `sys-usb`. Reasons: it follows `SECURITY.md`; the maintainers fix security reports themselves; the prototype fix used in the lab was written by other models (evidence only, not submittable); a patch would need a new Fable-or-fallback-written commit, a shape review and a new end-to-end run on a lab with SecureDrop Workstation installed.

Maintainers' preference, evidence: (1) `SECURITY.md` names private mail. (2) The last security fix in this file (5dcd32f, 1.9.1) went out through their own advisory GHSA-mp93-xwqc-7rm5, so they write security fixes themselves. (3) Issue #1481 is the design that moved auto-attach into dom0. Its threat-model notes list "A malicious device is auto-attached to sd-devices" as a known property, and its "Simply Auto-attach" proposal attaches a device when it matches "the desired interfaces". So the mail cites #1481, says what is new here (the keyboard interface of a storage device goes along, and it reaches a console login in `sd-devices`), and gives the fix as their own rule applied to every interface. A fix that drops auto-attach (confirm-once in #1481) is their product choice to make, so the mail only mentions it as the other option.

B. Mail plus patch (inline below the report, or a PR after they answer). Needs a patch written by the lane writer, a shape review on the exact tree, and a full stock / patched / reverted run plus a normal-use regression (plain export drive still attaches, printer still attaches) on a lab with SecureDrop Workstation installed. A public PR would also go around the private channel their policy names.

C. Public GitHub issue: excluded, `SECURITY.md` asks for mail.

## Open questions for the council

1. Mail subject: keep the `[sec:mid]` suffix or not. Rule 7b names issues and PRs; a private mail to a security contact is neither. Check what `qubes-description-quality` says for mail subjects.
2. Second layer: mention in one sentence that `sd-devices` does not need an active login console or a passwordless `user` (the tty1 getty is a separate non-security note for qubes-core-agent in our tracker), or leave it out to keep one problem per report.
3. Evidence split, stated honestly in the mail: the real SecureDrop Workstation install (`make dev-all`, `sd-devices` on the grsec workstation kernel; lane EXP-U58, Gemini 4 Neon; checked by EXP-U58-ver, Opus) showed the whole-device attach, the keyboard as an input device in `sd-devices`, key events arriving, `getty@tty1` active and `user` without a password; the console login and root shell were shown on a hand-built template with the stock kernel (EXP-U37-ver, Opus). The mail must not claim the full chain on the real install unless a new run shows it.
4. Trade-off of the all-interfaces rule: a multifunction printer that also has a storage or vendor-specific interface would stay in `sys-usb`. Say so in one sentence and leave the choice of extra allowed classes to them, or leave it out. Also: whole-device passthrough lets a device change what it presents after it is attached, so the filter alone covers devices that show the keyboard at plug-in time; that is the case for question 2.

## Files

- `planned/sdw-usb-attach-composite-keyboard.mail.txt`: To, Subject and body.
- `proof-for-publish/freedomofpress__securedrop-workstation__usb-attach-composite-keyboard/`: README.md (written by the lane writer) and scrubbed logs (no lab host, qube, lane or test-device vendor/serial names).
- `council/`: plan and text rounds, `RESPONSES.md`.
- Queue item `JUDGE-QUEUE/items/EXP-U37-04-FABLE.json`, kind `mail`, To and its source in `notes`, proof folder path, model record. It supersedes the held item `EXP-U37-ver-sdw-usb-composite-keyboard`.

## Duplicate check (repeat right before writing)

`docs/submissions.md`: only freedomofpress/securedrop-workstation#2070 and #2071 (USB drive labels, unrelated). Repeated 15 Dec ~12:25 UTC: GitHub issue search of the repository for composite, keyboard or HID (23 hits, none about attaching a keyboard interface; #324 is the old export auto-attach feature), our items in the freedomofpress org (only #2070 and #2071), `RESUBMIT-20261214/ACTIONS.md` (only #2070 and #2071), JUDGE-QUEUE items, claimed, done, held and verdicts (only the held `EXP-U37-ver-sdw-usb-composite-keyboard`, which this item supersedes). Nothing covers it.
