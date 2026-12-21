# XEN-QI-15-issue plan (new-issue on QubesOS/qubes-issues, [sec:low], Minor bug report template)

Problem: on Qubes OS R4.4 development builds where Xen uses FRED, whoever controls the kernel of a PV domain (a qube switched to PV mode, or a PV stub domain) can receive page-fault addresses of dom0 and other PV domains on the same CPU. Xen has no fix and no XSA yet, so the Qubes OS team needs a tracking issue that states the real risk.

What the reader must learn first (Brief summary, first lines, QSB form): the attacker (controls the kernel of an unprivileged 64-bit PV domain: a qube switched to PV mode, which isn't the default, or a PV stub domain kernel), what crosses the boundary (page-fault addresses, not memory contents, of dom0 and other PV domains on the same physical CPU), the precondition and how common it is (R4.4 with FRED in use: the default on FRED-capable AMD CPUs (Zen 6), opt-in `fred=1` tech preview on Intel; R4.4 runs dom0 and the stub domains in PV mode), and what was shown (Bochs emulator only: 12 dom0 addresses in 250,000 returns on stock Xen 4.22.0). Then the effect on users in one plain sentence.

Facts that carry the low severity: only addresses leak; emulator only, no real FRED hardware; it needs control of a PV kernel; only the unreleased R4.4 on rare FRED hardware; R4.3 isn't affected; `fred=0` works around it.

Options:
- A. Full six-heading report: grounds and limits visible; the measured results (stock 4.22.0, the R4.4 development hypervisor, the reversed assignment or `fred=0`) under Expected and Actual; cause pointer, upstream status, the 17 Dec Xen security report, the workaround and the open question under Additional information.
- B. Short pointer issue: one to three sentences and the proof link, everything else on the proof page.

Trade-offs: A is longer (aim near the p75 of 225 visible words in `templates.md`), but the team can set the severity from the issue alone. B is quicker to read but hides the precondition and the limits that set the priority. D3.1 keeps pointer-only issues for cases where a PR carries the explanation, and here there is none (upstream Xen code).

Maintainers' preference: A. Evidence: the user asked on 21 Dec for issues with "information about actual impact / risk, verified, so Qubes OS team can track with proper severity"; the user's 14 Dec note on qubes-issues#11412 (AGENTS.md) that the grounds must be clear "from the issue description alone"; the Minor bug template marmarek added for minor issues found by AI agents uses the same six headings (`templates.md`); QSBs state limits as precisely as the impact (D4.3).

Leaves out: how the tests reach the code path beyond one clause (no exploit steps or code); test internals and the Bochs commit; the advisory link (its folder name says "outside threat model" next to a `sec` tag, which would confuse, and the proof page is the one link); the three claims the priority judge removed (a QEMU compromise as enough; the 12 addresses coming from the R4.4 hypervisor; `fred=0` stopping cross-domain leaks on the R4.4 hypervisor); duplicate-check notes, lane and lab names.

Task line for prose_writer.py:
Write the body of a Minor bug report, with the six template headings in order and no title line, that lets the Qubes OS team track this unpatched Xen issue at its real severity: Brief summary opens with the security grounds (the attacker and what it controls, the boundary, the precondition and how common it is, what was shown in the emulator), then the effect on users in one plain sentence; Steps to reproduce gives the `xl dmesg` check, the proof link and the names of the scripts and tests the proof runs; Expected and Actual give the measured results; Additional information gives the cause pointer, the upstream status, the 17 Dec report to the Xen security team, the `fred=0` workaround and what wasn't tested; write no exploit steps or code, and make the last line exactly: Written with AI assistance: AI agents ran the emulator tests and checked these facts against the Xen sources, Claude Opus 5.5 wrote this text, and GPT 6.3 Astra reviewed it.

Council: one round on the result (`--kind issue`, FACTS.md as context, the title as a second one-line artifact), per the brief; rounds 2 and 3 only if the round blocks or the critic is not GPT 6.3 Astra (the disclosure names it).

Decision: option A, the full six-heading report. Round 1 (GPT 6.3 Astra) was clean and kept the structure, cutting the text from 578 to 500 words. Its cuts reworded two security-ground sentences and the style check then failed, so two sentences were revised and round 2 ran on the revision (RESPONSES.md in round-1, NOTES.md).
