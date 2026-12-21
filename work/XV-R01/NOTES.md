# XV-R01 lane notes

skills loaded: qubes-code-quality (with references/repos/xen.md), qubes-description-quality, clear-human-communication 2026-12-21T10:01Z
skills loaded: qubes-code-quality, qubes-description-quality, clear-human-communication 2026-12-21T11:31Z (again, after the context was cut and resumed at 11:00Z; no repository was edited, so the repo guide wasn't needed again)
model: anthropic/claude-opus-5-5 (PI_MODEL=claude-opus-5-5, PI_PROVIDER=anthropic, lane.conf "anthropic/claude-opus-5-5 max")
host: qubes-lab-aws2, boot_id e8ad5338-df7d-4ce8-b79d-67546ebeb636

Trees: r44 and r43 under /srv/lanes/xenwave/trees; dev-qubes = QubesOS/xen dev-qubes 119f9b8f47 in /srv/qubes-lab/repos/xen on aws (not shallow). dev-qubes commits that change the nested SVM leads (all after 4.22.0, content-checked against r44): 4d069a84ee (destroy), d1a5335baa (BUG to domain_crash), bf28617ffa (ignore EFER.SVME clear from L2). The dev-qubes msi.c diff against r44 only drops redundant asserts and NULL checks and changes the pci_prepare_msix() arguments.

The four reviewer lanes ran on ai-gateway gemini/gemini-4-neon only (assistant messages in their out.jsonl: XF44-0044-R 276, XF44-0045-R 192, XF44-0053-R 120, XF44-0147-R 189). They are the redos asked for in R/XV-005/REDO.tsv (nsvm_vcpu_destroy, svm_vmexit_do_clgi), R/XV-006/REDO.tsv (vlapic_adjust_i8259_target) and R/XV-016/REDO.tsv (_pci_cleanup_msix).

No tests were run and no test or demonstration code was written. Nothing was queued, posted or published; there is no proof-for-publish folder.

Style check: I ran `style-check --kind issue` on SUMMARY.md and VERIFY.md for information. Its FAILs are the rules for public texts (the disclosure trailer, model names, audit IDs, host names and paths). These files are lane records for the orchestrator: the brief asks for the model record in SUMMARY.md, and the lane and tracker references are what a reader of a verdict needs. None of this text is posted or published. The W11 warnings (identifier density) come from code-level reasoning with file:line references, which is what a verification note has to carry.
