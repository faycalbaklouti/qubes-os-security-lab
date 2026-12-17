# Responses to council EXP-U37-04-FABLE, round 1 (plan)

Written 17 Dec 2026 by lane SG-D1-EXP-U37-04-FACTS (Claude Opus 5.5), which continues this item after EXP-U37-04-FABLE stopped (host unreachable) and EXP-U37-04-FABLE-A2 was declined before it answered. The plan these points judged is replaced by SG-D1-EXP-U37-04-FACTS/PLAN.md, which takes the answers below. Round 2 judges the mail text (`--kind mail`).

## GPT 6.3 Astra, blocking

1. Two test environments combined. Accepted. The subject names only what both runs showed (the keyboard function reaches sd-devices). The opening and the evidence keep the runs apart: the full install with SecureDrop's kernel showed the attach, the keyboard device and its key events in sd-devices; only the test template with the stock Qubes kernel showed the login and root. Where the mail infers that the login would also work on the full install, it says "probably" and why (PLAN decisions 1 to 3).
2. Policy bypass claim unsupported. Accepted. The mail makes no claim about `qubes.InputKeyboard` or about getting around the category filter. It says that the service checks interface categories but attaches the whole device, and what follows from that. The part #1481 already lists is kept apart from the new part (PLAN 4 and 5).
3. Proposed restriction presented as their requirement. Accepted. The strict match is a proposal. The mail states its cost (multifunction printers lose auto-attach) and the limit of the evidence (one test change on one full install, printers not tested). It doesn't say the project requires it (PLAN 6).
4. Publication status and channel. Accepted, checked at writing time. The tracker advisory and both proof pages are public since tracker commit dc35dac7 (16 Dec 2026, 18:52 UTC), and the three permalinks answered 200 logged out on 17 Dec shortly after 01:29 UTC. The mail goes privately to the address in SECURITY.md, says the finding is already public with the links, and says there is no embargo because the audit publishes what it verifies. That is stated as our policy, apart from what their policy asks (PLAN 7).

## GPT 6.3 Astra, non-blocking

- Subject tag. Accepted: no tag in the subject.
- Opening led with implementation. Accepted: the mail opens with the attacker, what they control and the boundary.
- Mechanism buried. Accepted: "the service checks interface categories but attaches the whole device" comes first, then the code link.
- Mitigation ownership. Accepted: the proposal changes the match in `on_usb_added()` and reuses the category map; it proposes no new workflow and names confirm-once only as the option #1481 already has.
- Compatibility and verification. Accepted: the printer trade-off is stated, and the tested cases are named (composite device, plain storage device, the change undone).
- Console configuration. Partly accepted. The mail makes no claim about what sd-devices needs. It keeps one sentence that masking getty@tty1 or locking `user` in sd-devices would also close the login path, marked untested, because Gemini's blocking point 3 shows a reason that changes the fix decision: a check at plug-in time sees only what the device presents then, and the whole device is passed through (kind review, remediation note).
- Alternative designs. Accepted: confirm-once is described as their own proposal from #1481, not as dropping auto-attach.
- Patch rationale. Accepted: the mail doesn't say the maintainers write fixes themselves; it only carries no patch.
- Evidence and presentation. Partly accepted. Plain text, the tested revision, a short observed result, no internal IDs, no review history, no HTML. The mail links the advisory and the two proof pages instead of one link, because each evidence tier sits on its own page and the reader needs to reach both without a detour.
- Duplicate check and handoff. Accepted: repeated on 17 Dec (submissions list, snapshot, ACTIONS, every queue folder, upstream search and open PRs including #2077, which changes only policy files). The new queue item supersedes the held one.
- Attribution of preferences. Accepted: SecureDrop's preferences are taken only from SECURITY.md, #1481 and their advisory of 19 Nov 2026.

## Gemini 4 Neon, blocking

1. Evidence tiers. Accepted, as GPT point 1: no claim of login or sudo on the full install; the login and root are stated as shown on the test template with the stock kernel.
2. Mail structure. Accepted: subject without tag or function name; the four grounds in the first paragraph; the public status early with fixed commit permalinks; full URLs; a short indented block of the decisive lines in plain text; a `Models used:` line and `Written with AI assistance.` at the end; style-check `--kind mail` without `--title`, since the tag rule covers issues and PRs.
3. #1481, fix condition, trade-offs, later changes. Accepted: two sentences on what is new against #1481; the condition is "at least one interface, and every interface storage" (printers: an allowed set), so an empty interface list doesn't match; one sentence on printers; one sentence on a device that changes its interfaces after the attach, with the second layer in sd-devices marked untested; sd-printers named as the same code path, not run.

## Gemini 4 Neon, non-blocking

- Sibling callers of `usb_attach()`. Checked on main 047452ae: `on_usb_added()` is its only caller, and the service has no startup scan.
- sd-printers untested. Accepted: stated in the mail's not-tested sentence.
- Proof folder hygiene. The proof pages were already published by the tracker at dc35dac7. The mail carries no code and links only those published pages.
- AI-policy check. Checked on main 047452ae: the repository has no CONTRIBUTING file, and its Markdown, reStructuredText and .github files have no AI policy. The mail discloses the models anyway.
- D0 wording of the old plan. Accepted: the mail is written fresh from the fact sheet by prose_writer.py, then cut in round 2 and style-checked.

## Choice

Option A, chosen by both critics: a private plain-text mail with the fix in words and no patch.
