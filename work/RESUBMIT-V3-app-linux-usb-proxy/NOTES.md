# Lane notes: RESUBMIT-V3-app-linux-usb-proxy

Lane host aws2. Model: Claude Opus 5.5 (anthropic/claude-opus-5-5, PI_MODEL; the writer gate chose it while Fable 5.2 access is constrained). Transcript: /srv/lanes/RESUBMIT-V3-app-linux-usb-proxy/out.jsonl (every assistant message so far claude-opus-5-5).

skills loaded: qubes-code-quality, qubes-description-quality, clear-human-communication, qubes-submission-council 2026-12-16T04:44Z
guide read: qubes-app-linux-usb-proxy (references/repos/qubes-app-linux-usb-proxy.md) 2026-12-16T04:44Z

## Work log
- WORKING: RESUBMIT-V3-app-linux-usb-proxy - survey. GitHub snapshot (taken 2026-12-16T04:07:35Z) and anonymous API (2026-12-16T04:45:16Z): #65 open, head a6c13960, mergeable_state dirty (CONFLICTING), 0 comments, 0 reviews, no labels. qubes-issues#11379 open, 0 comments, labels P: default, C: usb proxy, needs diagnosis, pr submitted, affects-4.3.
- Lab clone /srv/qubes-lab/repos/qubes-app-linux-usb-proxy fetched: origin/main 9d4e53d72a82 (marmarek, 2026-12-15T03:50:56+01:00, Revert "Query attachments from cache", reverting fbe494a2). Nothing after it. fbe494a2: branches origin/main, origin/master only; tags mm_4591e95c, mm_9d4e53d7 only (no version tag, not on release4.3).
- AST comparison of core3ext.py functions (this lane): get_all_devices, on_device_list_attached, attachment, _load_interfaces_from_qubesdb, on_device_detach_usb are identical on v4.3.6, v4.3.8 and origin/main 9d4e53d; get_all_devices and on_device_list_attached differ on 4591e95 (the base #65 was written against).
- Earlier rework RESUBMIT-CODE-app-linux-usb-proxy-w2 (Claude Opus 5.5, 15 Dec) decided to withdraw #65 and close #11379 (plan council RESUBMIT-CODE-usb-proxy-w2-PR65, round 3 RESULT: clean, choice A) but wrote no comments, no STATUS and no queue item. Its EVIDENCE-65.md is reused (unit arms on aws4-lab-dom0, revert reason on #58); I re-checked the facts above myself.
- RESUBMIT-V3-ISSUES-qi-7 skipped #11379 (SKIPPED.md: bug gone upstream) and left the comment/close decision to the orchestrator. No queue item for #65 or #11379 exists in items, done, held or claimed.
- Attribution (RESUBMIT-ATTRIB/attribution.json, DEEP-ATTRIB): #65 patch a6c13960 written by Gemini 4 Carbon (26 of 28 added lines). Under the 14 Dec rule it could not ship without a Claude rewrite; withdrawing makes that moot.
