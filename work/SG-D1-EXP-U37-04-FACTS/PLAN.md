# PLAN: private report to SecureDrop of the composite USB keyboard path (EXP-U37-04)

Lane SG-D1-EXP-U37-04-FACTS, 17 Dec 2026. It continues the council record COUNCIL/EXP-U37-04-FABLE: round 1 judged the plan of EXP-U37-04-FABLE, and this plan replaces it with the answers in round-1/RESPONSES.md. Writer: prose_writer.py on the writer gate's model (Claude Opus 5.5 on 17 Dec 01:2x UTC). Facts come only from verdicts, summaries and published pages (FACTS.md lists them).

## Problem

SecureDrop Workstation's dom0 attach service passes a whole USB device to sd-devices when any one of its interfaces is USB storage, so the keyboard function of such a device reaches sd-devices without a prompt. On a test template built with SecureDrop's provisioning steps, that keyboard logged in on tty1 as `user` with no password and got root through sudo; on a full install with SecureDrop's kernel, its key events arrived in sd-devices, and no login was tried.

## Options

A. Private plain-text mail to <email>, the fix described in words, no patch. Chosen.
B. Mail plus patch. Needs a new Claude-written patch, a shape review and a stock, patched and reverted run on a full install with a printer regression check. None of that exists, and the lab test change was never meant to be sent.
C. Public issue or PR. Excluded: SECURITY.md says "please DO NOT file a public issue".

Maintainers' preference, with evidence:
- SECURITY.md (main 047452ae): private report by email to <email>, GPG optional.
- Issue #1481 (their design issue for the dom0 service): lists "A malicious device is auto-attached to `sd-devices`" under the current threat model, keeps auto-attach to avoid user mistakes, and proposes confirm-once. So the match rule is their design choice; the mail gives the tested strict match as a proposal with its cost.
- GHSA-mp93-xwqc-7rm5 and their 19 Nov advisory: they judge impact by the qube's role (offline, disposable, exported documents) and confidentiality. The mail uses their terms: sd-devices, sys-usb, auto-attach, export drive, journalist.

## Text decisions

1. Subject: plain, no `[kind:priority]` tag (rule 7b covers issues and PRs; both round-1 critics). It names what both runs showed: the keyboard function of a USB drive reaches sd-devices.
2. First paragraph, the four grounds: the attacker (someone who gets a USB device plugged in, for example a tampered export drive, or a compromised sys-usb) and what they control (the interfaces and the keys typed); the boundary (sys-usb into sd-devices, the qube that gets every export); the precondition (default setup, no prompt); what was shown, per run.
3. The two runs stay apart everywhere. Full install with SecureDrop's kernel: attach, keyboard device and key events in sd-devices, getty@tty1 active, `user` with no password. Test template with the stock Qubes kernel: login on tty1 and root through sudo. "Probably" marks the inference that the login would work on the full install too.
4. Cause in a few sentences: the service checks interface categories but attaches the whole device; then the three defaults in sd-devices as a three-line plain list.
5. The new part against #1481, in two sentences: #1481 lists the auto-attach of a malicious device; new here is that a storage device's keyboard comes along and gets root without an exploit.
6. Fix as a proposal: attach only a device with at least one interface and all interfaces storage (printers: an allowed set). Tested once on the full install as a test change. One sentence each: multifunction printers lose auto-attach (untested); a device that changes its interfaces after the attach is probably not covered, and masking getty@tty1 or locking `user` in sd-devices would close the login path (untested).
7. Status at send time: main 047452ae (16 Dec) has the same service and Salt states. The finding is public in our tracker since 16 Dec, linked; there's no embargo because the audit publishes its findings; mailed here because SECURITY.md asks for private reports.
8. Not tested, one sentence: login on the full install, a template made by sdw-admin, real hardware, sd-printers, what root in sd-devices can reach.
9. Evidence: three decisive lines from the login run, indented plain text. Links as full URLs on their own lines: advisory, the login-run proof page, the full-install repeat.
10. End: one `Models used:` line taken from the transcripts, then `Written with AI assistance.`

Left out: the "Am I affected?" commands (not run in that form; the advisory has them), lab setup and the autorepeat change (proof page), severity words and CVSS, offers or "let me know".

## Mechanics

prose_writer.py writes from FACTS.md with three FPF texts as examples (their advisory, its GHSA text, #1481). Round 2 of COUNCIL/EXP-U37-04-FABLE runs `--kind mail` (cut-only and reader test) on the exact text; style-check `--kind mail --repo freedomofpress/securedrop-workstation`. Queue item SG-D1-EXP-U37-04-FACTS-mail supersedes the held EXP-U37-ver-sdw-usb-composite-keyboard.

## Duplicate check (17 Dec 01:2x UTC)

docs/submissions.md (list of 01:03 UTC): only freedomofpress/securedrop-workstation#2070 and #2071, both about a USB path with a space. GITHUB-SNAPSHOT (00:35 UTC): the same two. RESUBMIT-20261214/ACTIONS.md: the same two. JUDGE-QUEUE items, claimed, done, held, held-archive, held-released and verdicts: no mail to freedom.press was sent; the only item for this finding is the held verifier mail. Upstream: main 047452ae has no change to the service or the Salt states since b7f8edbd55; the verifier's searches found no issue or PR about it, and #1481 is the related design issue.

## Choice

A, with decisions 1 to 10. Both round-1 critics chose A.
