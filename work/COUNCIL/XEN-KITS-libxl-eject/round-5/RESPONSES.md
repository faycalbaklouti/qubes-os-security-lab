# XEN-KITS-libxl-eject, answers to round 5 (arbiter round)

Author of the answers and the revised mail: Claude Opus 5.5, 2026-12-15. Valid critiques: GPT 6.3 Astra (1 blocking
point), Gemini 4 Neon (none, "ready") and Gemini 4 Carbon (none, "ready"). This was the arbiter round after four
rounds, and its outcome is followed: the one blocking point is a correct fix of fact, applied below. Round 6 judges
the exact final text, because a judge sends only a text whose last round is clean.

## Decisions on the two kept points (the question of this round)

- XSA history before the explanation of the failure: kept. All three critics would keep it (Astra: "Keep the XSA
  history first"; Neon and Carbon: keep both structural choices).
- Source list before the reproduction: kept. Neon and Carbon keep it; Astra prefers the reproduction first and says
  that is "not an explicit ordering rule". The maintainers' own document decides: Xen's AGENTS.md section 5.4 ("What
  the report contains", lines 427-446 at 63ff34b475b8) lists the affected code with file, function and line before
  "how far it was verified".

## GPT 6.3 Astra

Blocking:
1. Backend read timing: accepted. The callback reads the eject node (libxl_disk.c:30), returns unless it holds
   "eject" (32-33), acknowledges it (35-39) and only then reads the backend pointer (44). Paragraph 4 now says: "When
   xl enables the event, libxl_evenable_disk_eject() reads "dev" from the frontend directory and saves the path of its
   backend node. When disk_eject_xswatch_callback() finds "eject" in the eject node, it clears the node and only then
   reads that backend node." The code list now cites libxl_disk.c:30-77 for the callback. The evidence file records
   the lines in "Added for round 6".

Non-blocking:
- Libvirt and qubesd: resolved, as the critic says. Kept.
- Subject, recipient, disclosure status, opening and scope, observed and inferred consequences, test attribution,
  single link: kept, as the critic advises.
- XSA history versus immediate explanation: kept (see the decisions above).
- "The frontend has no "dev" node": accepted ("By default, the frontend has no "dev" node, ...").
- Source references versus reproduction: kept (see the decisions above).
- Fix sentence (S6): accepted, split. "A fix has to make libxl read the backend pointer and "dev" for this event from
  the toolstack-owned /libxl path again. The eject node it watches stays in the frontend, and
  libxl__domain_device_libxl_path() already builds the /libxl path."
- Mail format and the Models used line: agreed, kept on one line.

## Gemini 4 Neon (no blocking points)

- Fix sentence (S6): accepted, as above.
- "get past the NULL" (W1): accepted ("a guest could avoid the NULL device name with its own "dev" node ...").
- "test" in two senses (T3): accepted ("In a check of the libxl event API on 13 December, a program in dom0 rewrote
  that node, and the event then carried backend domid 99.").
- Move the classification question to the end of paragraph 5: kept at the end of the XSA history, which gives the
  reason to ask; Astra and Carbon keep it there.
- CHOICE: agreed.

## Gemini 4 Carbon (no blocking points)

- Round-4 fixes verified: noted. Carbon read the backend pointer as read "each time the eject watch fires", as the
  round-4 text said; Astra's point corrects that wording, and the new text gives the order the code has.
- Arbiter trade-offs 1 and 2: kept, as Carbon chooses (see the decisions above).
- Routing, scope, untested path, format, trailers: kept.
- W11 on "(hdc in my test)" and on the files sentence: kept. The device name ties the untested path to the
  reproducer, and the two file names are what a reader checks.
- Fix sentence (S6, W11): accepted, as above.
