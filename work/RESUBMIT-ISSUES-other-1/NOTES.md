# RESUBMIT-ISSUES-other-1 lane notes

skills loaded: qubes-description-quality, clear-human-communication, qubes-code-quality, qubes-submission-council 2026-12-15T13:46Z
host: <lab-host> (lane host aws2), boot_id f5499e3c-8777-430a-b19c-e05bdad32330
writer model: anthropic/claude-opus-5-5 (PI_MODEL; writer gate moved this lane from Fable 5.2 to Opus 5.5, family.note 13:34Z)

## Resume check (15 Dec 13:35Z)
attempt-1 (11:55-12:06Z) ended after 21 turns of provider 503 errors, attempt-2 (12:08-13:08Z) on a model suspension error; neither made a tool call, and no lane dir existed on the lab host. No VMs, builds or monitors were started by earlier attempts. Started fresh.

## Upstream state checked by clone (15 Dec ~13:45Z)
| repo | default branch head |
|---|---|
| BawdyAnarchist/quBSD | 54b18b3 (2026-12-14) |
| Gizooyx/qubes-os-helper | 53da352 (2026-08-13) |
| Kicksecure/open-link-confirmation | 064fb33c |
| Kicksecure/privleap | f78dcfdd (ArrayBolt3 arraybolt3/trixie: 64790b1 reset, b147e2b duplicate check) |
| Kicksecure/sdwdate | 8bc75a5 (deb.kicksecure.com trixie: 3:29.6-1, trixie-developers 3:29.7-1) |
| Kicksecure/systemcheck | 53be64f2 (all five legacy rules still in etc/sudoers.d/systemcheck) |
2026-12-15T14:2xZ session moved by the retry engine from anthropic/claude-opus-5-5 to ai-gateway-anthropic/claude-opus-5-5 (same model, Claude Opus 5.5)

## Fact corrections found while writing (15 Dec)
- sdwdate#60: the 8 h grace (e9663cc) is first in 3:29.7-1, not 3:29.6-1 as the old body and the tracker proof README say. The tag 29.6-1 doesn't contain e9663cc, and the stable 3:29.6-1 .deb has no CONSENSUS_FAST_GRACE. Today 3:29.7-1 is only in trixie-developers, so stable users are bounded by valid-until. The README fix is a follow-up for the tracker docs.
- qubes-os-helper#1: the old "(executed as dom0 root even under test=True)" holds for a highstate with test=True (Salt syncs custom modules in call_highstate whatever the test flag; autoload_dynamic_modules defaults to True) and when qubes-mgmt-salt-base is updated (its RPM %post runs saltutil.sync_all). It doesn't hold for the helper's own "Test (dry run)", which is state.apply <formula> test=True, so state.sls with no sync_mods. PR #2's body cites #1 for "even with test=True" (follow-up for the PR-body lane).
- open-link-confirmation#5: upstream CPython release tags (3.13.5 to 3.14.2) lack the webbrowser dash check, but Debian 13's python3.13 3.13.5-2+deb13u5 has it as a CVE patch (sources.debian.org). The text says "the Python webbrowser module in Debian 13".
- systemcheck#7: there are five rules, not four. PR #8 removes five.
- quBSD#13: the copy lease is 20 s in the code (the spec says 10 s). The broker's spec states the isolation goal that the bug defeats (spec line 123).

## style-check WARN answers (drafts of round 2)
- quBSD#13, qubes-os-helper#1, open-link-confirmation#5: 0 FAIL, 0 WARN.
- systemcheck#7, sdwdate#60: one WARN S6 long_sentence on the "Models used:" line. The line has the format D2.1 requires and lists every step, so it stays one sentence.
- privleap#11: WARN lead, S11 and W11 are all on the first sentence, which ArrayBolt3 quoted on 13 Dec. It stays word for word (D3.8, task rule). The fourth WARN, S6, is on the "Models used:" line, as above.
- Visible words (information only): quBSD#13 348, sdwdate#60 403 (standalone report with no PR, so it carries the explanation), qubes-os-helper#1 301, open-link-confirmation#5 192, systemcheck#7 182, privleap#11 130.

## Council runs
- 14:21Z first plan rounds started under a monitor with a 45 min deadline; stopped at 14:47Z before any critic started (host saturated: about 49 critics for non-bulk items, RESUBMIT items wait below 42). Nothing was critiqued.
- 15:05Z all twelve rounds (1 plan, 2 prose) restarted detached on the final inputs. The #60 plan and fact list had a wrong version claim (3:29.6-1 has the grace), and other fact lists had changed since 14:21Z. #1 round 2 restarted again at 15:08Z after "home directory by default". No critic had started, so nothing was lost. Inputs checked against the lane files by sha256 (all OK).
- Queue kind: the brief says body-edit and every sibling RESUBMIT-ISSUES item uses it; post_apply.py applies issue-edit. Each item carries the issue-edit keys too (target owner/repo#N, title, old body and title sha256 as seen, target_state_seen, last_other_activity_seen).
