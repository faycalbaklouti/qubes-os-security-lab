# XEN-KITS-libxl-eject, answers to round 1

Author of the answers and the revised mail: Claude Opus 5.5 (the writer gate fell back from Claude Fable 5.2),
2026-12-15. Valid critiques: GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon. The Claude Fable 5.2 slot returned
nothing and counts as not done. Impact wording is taken from VERDICTS.md and the logs, not re-derived.

Facts rechecked at staging 217b999d4264. `libxl_evenable_disk_eject()` reads backend and dev from the frontend
path (libxl_disk.c:107-116). `disk_eject_xswatch_callback()` parses the backend domid and type (55-58) and copies
vdev (72). `libxl_cdrom_insert()` has the strcmp() at 1012. xl unpauses at xl_vmcontrol.c:1030, enables the event
at 1065 and handles it at 1167-1169. XSA-175 is e4dccc73a36f, XSA-178 is c69871a2fb26 plus 62b4d4769ca3 (on
staging; 899205dc8e02 is the stable copy), and 43a858403e9d switched both reads. The event-field check of 13
December shows `backend_domid=99 ... vdev=(null)` unmodified and `backend_domid=0 ... vdev=hdc` fixed.

## Gemini 4 Carbon

Blocking:
1. Mechanism and the claim about plain eject: accepted. Writing eject alone crashes the monitor. The backend
   rewrite is a separate effect that feeds a guest-chosen backend domid into the event, shown by the event-field
   check. With the fix, "a plain guest eject worked", which is no longer described as having kept working.
2. XSA history: accepted (XSA-175 for the backend pointer, XSA-178 for the device name, 43a858403e9d for both;
   12-digit hashes and subjects).
3. Intermediate calls and the sink: partly accepted. The path block adds disk_eject_xswatch_callback() and the xl
   event handler. The sink is described in words ("would then use the guest-chosen backend domid when it writes the
   nodes of the new medium"). The cdrom_insert_ejected() and cdrom_insert_inserted() lines aren't listed, because
   that path was not run and the report says so.
4. Opening grounds: accepted (dom0, the tested tree and stub-domain ownership are in paragraph 1).
5. Models used: accepted. Gemini 4 Carbon is in review. Claude Fable 5.2 is in the code check for its 14 December
   owner note. "lab setup by Claude Opus 5.5" stays, because the EXP-U29 model attribution records it.

Non-blocking:
- "our tracker": accepted.
- Possessives: accepted ("the xl process in dom0", "the libvirt libxl driver").
- Heavy subjects, passives and an identifier in paragraph 1: partly accepted (one identifier left there, the node
  path the guest writes).
- Chained public sentence: accepted.
- Scattered narration: accepted (one scope sentence after the fix).
- Width: accepted.
- Unchecked sscanf of the backend type: out of scope. It is already recorded in the EXP-U29 findings, as its own
  item.

## Gemini 4 Neon

Blocking:
1. Conflation of backend rewrite and crash: accepted (as Carbon 1).
2. Trace and stub domain: accepted (callback and xl handler added; stub-domain ownership stated; the sink in words).
3. Folder with patches and the fix claims: accepted. The 13 December logs are copied unchanged into the
   patch-free proof folder, which is the only link. The fix is "read the backend pointer and dev from /libxl
   again, while it still watches the eject node in the frontend". The tested build's extra checks are disclosed.
4. Opening: accepted.
5. Models used: accepted. "lab setup by Claude Opus 5.5" is supported by the EXP-U29 SUMMARY ("Model
   Attribution").

Non-blocking:
- XSA-178 in the subject and text: accepted.
- Hashes: accepted.
- Architecture: rejected. Emulated CD-ROM drives exist only for x86 HVM guests, and the opening says HVM guest.
- Width: accepted.
- Possessives: accepted.
- Heavy subjects: partly accepted.
- Pronoun antecedents: accepted.
- Person and jargon: accepted.
- Parallel list: accepted (two imperative steps, then the result as a sentence).
- Appositive: removed.

## GPT 6.3 Astra

Blocking:
1. Speculative passage: partly accepted. The passage is marked as from the code, uses "would" and ends with "I
   haven't run that path." It stays, because it is why the report goes to the security team: XSA-175 and XSA-178
   treated exactly this read as a security boundary, and the event-field check shows the guest-chosen domid
   reaching the event.
2. Opening: accepted (crash of the monitor in dom0, the tested tree, no effect on another domain seen).

Non-blocking:
- Subject: accepted ("libxl: a guest CD-ROM eject crashes the xl monitor (XSA-175/178 regression)").
- Toolstack statement: accepted ("The libvirt libxl driver I checked doesn't enable this event").
- "I'm sending it to you because": accepted (removed).
- "our tracker" and the invitation: accepted.
- Source-only qualification: accepted (its own sentence after the fix paragraph).
- Example and log line: accepted (one log line, nothing cut).
- Fix as behaviour: accepted.
- Reverted result: accepted ("With the change reverted, the monitor crashed again.").
- Models used: kept on one line.
- Format: kept.
