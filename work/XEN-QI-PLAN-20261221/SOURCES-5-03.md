# SOURCES-5-03

- **Action and target:** REVIEW.md Verdict & Step 1 Item 5 (splits EXP-U39-03 as sec:mid); duplicate search across QubesOS/qubes-issues for MAP_PIRQ_TYPE_MULTI_MSI / allocate_pirq (0 matches).
- **Affected Qubes OS releases and packages:** REVIEW.md Step 1 Item 5; https://github.com/faycalbaklouti/qubes-os-security-lab/blob/583df300cd011b8445a5e78475debf73ca7a2725/proofs/xenproject__xen__multi-msi-explicit-pirq-crash/README.md .
- **Security grounds:** REVIEW.md Step 1 Item 5; /srv/qubes-lab/runs/completion-20261212/EXP-U39-XEN-FABLE/CLASSIFY.md ; https://github.com/faycalbaklouti/qubes-os-security-lab/blob/583df300cd011b8445a5e78475debf73ca7a2725/proofs/xenproject__xen__multi-msi-explicit-pirq-crash/README.md .
- **Evidence tier:** /srv/qubes-lab/runs/completion-20261212/EXP-U39-XEN-FABLE/CLASSIFY.md ; https://github.com/faycalbaklouti/qubes-os-security-lab/blob/583df300cd011b8445a5e78475debf73ca7a2725/proofs/xenproject__xen__multi-msi-explicit-pirq-crash/README.md .
- **What breaks for the user:** https://github.com/faycalbaklouti/qubes-os-security-lab/blob/583df300cd011b8445a5e78475debf73ca7a2725/proofs/xenproject__xen__multi-msi-explicit-pirq-crash/README.md .
- **Upstream status:** xenbits.xen.org/git-http/xen.git staging 4d908c5ec8 (xen/arch/x86/irq.c:2924-2969), stable-4.19 f671f965a5, stable-4.20 fd2ecf4e2b, stable-4.22 59e7e39179; REVIEW.md Step 1 Item 5.
- **Xen security report:** RECHECK.md Item 5; /srv/qubes-lab/runs/completion-20261212/EXP-U39-XEN-FABLE/CLASSIFY.md ; https://github.com/faycalbaklouti/qubes-os-security-lab/blob/583df300cd011b8445a5e78475debf73ca7a2725/docs/audits/exp-u39-2026-12-14.md .
- **Proof and reproduction:** https://github.com/faycalbaklouti/qubes-os-security-lab/blob/583df300cd011b8445a5e78475debf73ca7a2725/docs/audits/exp-u39-2026-12-14.md ; https://github.com/faycalbaklouti/qubes-os-security-lab/blob/583df300cd011b8445a5e78475debf73ca7a2725/proofs/xenproject__xen__multi-msi-explicit-pirq-crash/README.md .
- **Workaround:** https://github.com/faycalbaklouti/qubes-os-security-lab/blob/583df300cd011b8445a5e78475debf73ca7a2725/proofs/xenproject__xen__multi-msi-explicit-pirq-crash/README.md (no workaround).
- **Proposed title and provisional tag:** REVIEW.md Verdict & Step 1 Item 5 (sec:mid); style_check.py verification.
