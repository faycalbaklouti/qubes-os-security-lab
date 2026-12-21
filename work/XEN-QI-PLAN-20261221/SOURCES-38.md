# SOURCES-38

- **Action and target:** Direct GitHub REST fetch of https://api.github.com/repos/QubesOS/qubes-issues/issues/6829 and /comments (5 comments, last 2026-01-20T22:51:22Z); GITHUB-SNAPSHOT/QubesOS__qubes-vmm-xen__231.json and QubesOS__qubes-vmm-xen-stubdom-linux__78.json.
- **Affected Qubes OS releases and packages:** RECHECK.md Item 38; REVIEW.md Sources & Step 1 Item 38.
- **Security grounds:** GITHUB-SNAPSHOT/QubesOS__qubes-vmm-xen__231.json; https://github.com/faycalbaklouti/qubes-os-security-lab/blob/583df300cd011b8445a5e78475debf73ca7a2725/proofs/QubesOS__qubes-vmm-xen__stubdom-nic-hotplug/README.md ; RECHECK.md Item 38.
- **Evidence tier:** https://github.com/faycalbaklouti/qubes-os-security-lab/blob/583df300cd011b8445a5e78475debf73ca7a2725/proofs/QubesOS__qubes-vmm-xen__stubdom-nic-hotplug/README.md ; RECHECK.md Item 38.
- **What breaks for the user:** https://github.com/QubesOS/qubes-issues/issues/6829 ; https://github.com/faycalbaklouti/qubes-os-security-lab/blob/583df300cd011b8445a5e78475debf73ca7a2725/proofs/QubesOS__qubes-vmm-xen__stubdom-nic-hotplug/README.md .
- **Upstream status:** https://github.com/QubesOS/qubes-vmm-xen/pull/231 ; https://github.com/QubesOS/qubes-vmm-xen-stubdom-linux/pull/78 ; https://github.com/QubesOS/qubes-core-admin/pull/1029 ; https://github.com/QubesOS/qubes-core-admin/pull/1044 ; RECHECK.md Item 38; REVIEW.md Step 1 Item 38.
- **Xen security report:** GITHUB-SNAPSHOT/QubesOS__qubes-vmm-xen__231.json; https://github.com/QubesOS/qubes-issues/issues/6829 .
- **Proof and reproduction:** https://github.com/faycalbaklouti/qubes-os-security-lab/blob/583df300cd011b8445a5e78475debf73ca7a2725/proofs/QubesOS__qubes-vmm-xen__stubdom-nic-hotplug/README.md ; https://github.com/faycalbaklouti/qubes-os-security-lab/blob/583df300cd011b8445a5e78475debf73ca7a2725/proofs/QubesOS__qubes-core-admin__hvm-stubdom-netvm-change-v2/README.md .
- **Workaround:** https://github.com/QubesOS/qubes-issues/issues/6829 ('Shutting down the qube and restarting it is not an issue and the traffic goes to the expected NetVM').
- **Proposed title and provisional tag:** https://github.com/QubesOS/qubes-issues/issues/6829 ; RECHECK.tsv Item 38 (sec:mid); REVIEW.md Step 1 Item 38 (agree).
