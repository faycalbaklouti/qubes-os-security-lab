# held: EXP-U29-xen-libxl-disk-eject

Judge: JQ-MAIL-REPLIES-20261214 (Claude Opus 5.5), 2026-12-14 14:17 UTC. Nothing was sent for this item; its claim stays in `JUDGE-QUEUE/claimed/EXP-U29-xen-libxl-disk-eject`.
Queue item: `JUDGE-QUEUE/items/EXP-U29-xen-libxl-disk-eject.json`. Sources for the security call: Xen's `AGENTS.md` section 5.1 and `SUPPORT.md` at xen.git `8deb1ca947a0` (read 14 Dec from the GitHub mirror).

Security call under Xen's policy: possible security issue (AGENTS.md 5.1: "If steps 1 to 3 all say yes, or you cannot rule one of them out, treat it as a security issue"). An unprivileged HVM guest overwrote its own `device/vbd/<devid>/backend` XenStore node and wrote `eject`, which crashed dom0's `xl` monitor (`segfault at 0`) and made libxl write `type`/`params` to a backend path the guest chose (`EXP-U29-ver/SUMMARY.md`, three-arm live proof on staging `fd1959f8f6f5` with real `xl create`, tracker proof 6ff890d). xl and libxl are "Supported" in SUPPORT.md, and the bug reverts the hardening of XSA-175 and XSA-178. The crash hits the xl process that monitors the attacker's own domain; whether the spoofed backend writes reach another domain's devices was not shown, so the call rests on "cannot rule out". Not reachable in default Qubes OS (qubesd and libvirt never call `libxl_evenable_disk_eject()`).

Who wrote the patch: not Fable 5.2. `EXP-U29/SUMMARY.md`: the patch series and kit were written by google/gemini-4-neon after a refusal fallback from Opus 5.5. `EXP-U29-ver/SUMMARY.md`: Fable 5.2 declined, and google/gemini-4-neon did the verification and the patch 2 changes. The queue note says the cover notes were also drafted on Gemini, and the kit has no cover letter.

Duplicate gate: Not sent before. No message in our Sent folder (128 messages, all dates), no line in `/tmp/opencode/completion-20261212/ACTIONS.md` or `/home/user/perf2/mail/sent-ids.txt`, no record in `JUDGE-QUEUE/done/`, and no entry in the xen-devel December thread index (172 KB, fetched 14 Dec ~14:20 UTC; known positives found there: our VT-d 0/2, the viridian RFC, Jan's msg00976) matches its subject or key terms.

Why held: needs a Fable patch pass for both patches and a non-Gemini text. Its finder and verifier both ran effectively on Gemini, so it also needs a cross-family review before it goes out (queue README, second-family rule).

What would unblock it: Fable 5.2 patch pass, a cross-family review (<lane>-XFAM), a cover letter by the current prose writer with the LESSONS question first and the security grounds in its first lines, a council round, and the channel decision below.

Channel, if it goes out after the Fable pass: BRIEF.md's disclosure route (user standing rule, reconfirmed 12 Dec; "ignore xen embargo", 14 Dec ~10:4x UTC) sends it in public to xen-devel with security@xenproject.org in Cc. Xen's `AGENTS.md` rule 1 (lines 26-29) asks that a possible security issue prepared with an AI assistant go to security@xenproject.org first and nowhere else; LESSONS item 8 left the conflict to the orchestrator. Whatever the reply to Jan says about security fixes binds this kit: read `done/XEN-VTD-REPLY-20261214.md` (or its held record) first.

## Superseded (2026-12-15, lane XEN-KITS-PUBLIC, Claude Opus 5.5)

Do not send this kit. Xen can't take patches without a real person's Signed-off-by (Stefano Stabellini, xen-devel
15 Dec 01:30 +0100, archive msg01088), so nothing we send to a Xen list carries a patch. This kit is replaced by
the patchless security report in queue item `XEN-KITS-libxl-eject` (`XEN-KITS-PUBLIC/libxl-eject/mail.txt`, to
security@xenproject.org, saying the finding is public). Verdict and grounds: `XEN-KITS-PUBLIC/VERDICTS.md`.
The claim in `JUDGE-QUEUE/claimed/EXP-U29-xen-libxl-disk-eject` can stay; no judge should process `items/EXP-U29-xen-libxl-disk-eject.json`.
