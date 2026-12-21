# XV-035 lane notes

skills loaded: qubes-code-quality (SKILL.md and references/repos/xen.md) 2026-12-21T06:53Z. This lane writes verifier records only, no code, commit, PR, issue, mail or tracker text, so qubes-description-quality and clear-human-communication were not needed for a submission. No context compaction happened in this session.

guide read: xen 2026-12-21T06:53Z (references/repos/xen.md).

Host: aws2 (`qubes-lab-aws2`, boot_id e8ad5338-df7d-4ce8-b79d-67546ebeb636). Lab host reads went through `ssh aws`. No VM, no lab test, no test or demonstration code. The only script is `variants/run.sh`, a loop that calls `xenidx.py` for each line of `variants/runs.tsv`.

Trees: `/srv/lanes/xenwave/trees/r43` and `r44`. Newer code: `/srv/qubes-lab/repos/xen` on the lab host, branch `dev-qubes` at `119f9b8f47` (22 Nov 2026).

Inputs copied to `/srv/lanes/XV-035/in/` on aws2 (FINDINGS.md, LEDGER.tsv, LEDGER.times, STATUS, SUMMARY.md, CLASS.md of the ten lanes, and the VERIFY.md and VARIANTS.md of XV-019, XV-025 and XV-027).

Sha256 prefixes used for the "same code" statements (file in r43 / r44 / dev-qubes):

| File | r43 | r44 | dev-qubes |
|---|---|---|---|
| tools/libs/vchan/io.c | ce5f7dac2666 | ce5f7dac2666 | ce5f7dac2666 |
| tools/libs/vchan/init.c | 80ef286479cc | 80ef286479cc | 80ef286479cc |
| tools/vchan/vchan-socket-proxy.c | 36fcc62524b0 | 36fcc62524b0 | 36fcc62524b0 |
| tools/libs/light/libxl_pci.c | e68538bf7b54 | c41927f02fbd | c41927f02fbd |
| tools/xenstored/lu.c | ba9e8ef6d744 | e0694a91b20f | e0694a91b20f |
| tools/xenstored/watch.c | a2db98ad8f13 | 77ed043eca4f | 648faf7428cd |
| xen/arch/x86/acpi/cpu_idle.c | 6183fd767c27 | 4fa44dec25ef | 6ced70b1834e |
