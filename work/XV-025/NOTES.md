# XV-025 lane notes

skills loaded: qubes-code-quality repository guides references/repos/xen.md and references/repos/qubes-vmm-xen.md 2026-12-21T05:03Z. This lane reviews code and writes internal wave documents only (no patch, commit message, submitted text, tracker note or proof README), so the description skills were not needed. No context compaction happened.

Model: anthropic/claude-opus-5-5 (PI_MODEL claude-opus-5-5; family.note says the writer gate found Fable unavailable at start).

Hosts:
- aws2 `qubes-lab-aws2`, boot_id e8ad5338-df7d-4ce8-b79d-67546ebeb636: source reading in /srv/lanes/xenwave/trees, xenidx searches (`scratch/variant_runs.py`), ledger_check.py runs, transcript model counts, the libvirt driver source copy in /srv/lanes/RESUBMIT-V3-core-admin-1029/src/libvirt-files/.
- aws (lab host), boot_id 01ef7bf1-d7c3-428f-b267-d98f2b13ad88: read only. Reviewer lane dirs, the dev-qubes clone /srv/qubes-lab/repos/xen (119f9b8f47), the tracker, earlier lane records, `nm -D` of the setup lane's r44 libxenlight build, linux-next xen-pciback source. The only writes are this lane dir.

No lab, test, build or capacity use: this was a source review.

Inputs copied to aws2 scratch for reading: the ten reviewer lane dirs (CHECKLIST, FINDINGS, LEDGER.tsv, LEDGER.times, STATUS, SUMMARY), as they were at 05:01Z.
