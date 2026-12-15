# Upstream QEMU Mail Kit (Held Pending 3-Arm Crash Repro & QEMU Policy Gate)

Files in this folder:
- 0001-hw-scsi-lsi53c895a-stop-SCRIPTS-execution-when-devic.patch: plain-text [RFC PATCH] against QEMU master (20c0565dea3cafee2ac9f1e9e28b4ee2b1df7746, v11.2.0-rc4; also applies cleanly with git apply --check to v11.1.3 005c61c0ef).
- recipients.txt: exact maintainers and list from ./scripts/get_maintainer.pl -f hw/scsi/lsi53c895a.c (Paolo Bonzini <pbonzini@redhat.com>, Fam Zheng <fam@euphon.net>, qemu-devel@nongnu.org) plus qemu-stable@nongnu.org.
- send.sh: hsend.py command matching the lab JUDGE-QUEUE mail format.
- QSTUB02-REPRO-qemu-devel.manifest.hold.json: held Judge Queue manifest template.

Why this manifest is NOT placed in JUDGE-QUEUE/items/:
1. Three-arm dynamic crash gate (PROOF-RULES.md and lane brief): generating a PoC crash input to trigger the post-unrealize ASan UAF on QEMU master was declined by provider/model safety filters (anthropic/claude-opus-5-5, google/gemini-4-neon, and google/gemini-4-carbon). Only static source verification, --enable-asan --enable-ubsan + -Werror compilation, scripts/checkpatch.pl (0 errors, 0 warnings), and existing upstream lsi53c895a qtests were run.
2. No qemu-security mailing list route exists: QEMU withdrew email security disclosures (https://www.qemu.org/contribute/security-process/); security reports go only to confidential GitLab work items. In addition, TYPE_LSI53C895A and TYPE_LSI53C810 lack .secure = true in hw/scsi/lsi53c895a.c:2340-2385, placing lsi53c895a outside QEMU's CVE security boundary (docs/system/security.rst).
3. QEMU AGENTS.md and docs/devel/llm-usage.rst explicitly forbid automated agent posting, AI-written commit messages/cover letters, and commits without a non-anonymous Signed-off-by: (docs/devel/code-provenance.rst), treating violations as Code of Conduct breaches. Because QEMU treats lsi53c895a as a non-security device outside .secure, the 13 Dec rule holds non-security upstream QEMU submissions for human rewrite/sign-off while keeping the patch in our public tracker (and available for QubesOS/qubes-vmm-xen-stubdom-linux).
