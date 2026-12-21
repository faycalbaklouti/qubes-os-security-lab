# XV-012 provenance notes

skills loaded: qubes-code-quality repository guide `references/repos/xen.md` 2026-12-21T02:43Z. This lane writes no patch, commit message, submitted text, tracker note or proof README; the files here are internal wave records. The description skills and `style-check` were therefore not needed, and nothing was queued.

- Lane: XV-012, second review of XF44-0105 to XF44-0114 (chunks X44-0105 to X44-0114).
- Hosts (`/proc/sys/kernel/random/boot_id`):
  - aws2 `qubes-lab-aws2`, boot_id `e8ad5338-df7d-4ce8-b79d-67546ebeb636`: reads of `/srv/lanes/xenwave/trees/{r44,r43}`, `xenidx.py`, `ledger_check.py`, `shuf` sampling, transcript model counts. Scratch under `/srv/lanes/XV-012/scratch/`.
  - aws lab host `<cloud-host>`, boot_id `01ef7bf1-d7c3-428f-b267-d98f2b13ad88`: read-only `git show`/`git log` in `/srv/qubes-lab/repos/xen` (`dev-qubes` `119f9b8f47`), greps of `/srv/qubes-lab/tracker` (HEAD `56a3124fb`) and of earlier `XV-*`/`XF44-*` lane dirs. Writes only to `/srv/qubes-lab/runs/completion-20261212/XV-012/`.
- Inputs: the reviewers' files copied read-only from `R/XF44-0105` to `R/XF44-0114`; nothing in those dirs was changed.
- Model: Claude Opus 5.5 (`anthropic/claude-opus-5-5`, then `ai-gateway-anthropic/claude-opus-5-5`). Transport errors only, no refusals; see SUMMARY.md.
- Source review only. No tests, no test or demonstration code, no lab VM started.
- The write hook's comment checker flagged the dev-qubes source files copied into scratch for diffing. Those comments are upstream Xen's, in read-only reference copies, so nothing was changed.
