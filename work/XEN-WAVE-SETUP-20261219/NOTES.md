# XEN-WAVE-SETUP-20261219 lane notes

skills loaded: qubes-code-quality repository guides `references/repos/xen.md` and `references/repos/qubes-vmm-xen.md` 2026-12-19T11:24Z. The SKILL.md files of qubes-code-quality, qubes-description-quality and clear-human-communication were not needed: this lane writes no patch, commit message, submitted text, tracker note or proof README; README.md and SUMMARY.md are internal wave documents.

Model: anthropic/claude-opus-5-5 (PI_MODEL claude-opus-5-5; the writer gate chose Opus 5.5 because Fable was unavailable at start). Attempt 1 (11:14-11:16Z) was stopped by SIGTERM before it wrote anything.

Hosts (boot_id recorded for each command host):
- aws2 `qubes-lab-aws2`, boot_id e8ad5338-df7d-4ce8-b79d-67546ebeb636: orchestration, tests, index queries.
- aws lab host, boot_id 01ef7bf1-d7c3-428f-b267-d98f2b13ad88: clones, tree assembly, builds (podman, Fedora 41 image), ctags, cscope, DWARF extraction, embeddings. `lab-capacity.sh` answered CAPACITY OK before each build and before the embedding runs.
- perf3bm, boot_id 7824a2b8-eb42-41a8-83e8-a7c58072aefd: read only (`rpm -q`, `rpm -qi`, `rpm -q --changelog`, `rpm -V`, `xl info`, `ps`, `/boot/xen-4.19.6.config`). No lock taken, nothing changed.

Work directories: lane dir on aws `/srv/qubes-lab/runs/completion-20261212/XEN-WAVE-SETUP-20261219/` (`work/` holds the clones, builds, models and venv), scratch on aws2 `/srv/lanes/XEN-WAVE-SETUP-20261219/scratch/`, install `/srv/lanes/xenwave/`.

Pipeline (scripts in `scripts/` on aws, run in this order): `clone.sh`, `assemble_tree.py` (per tree), `image.sh`, `run_builds.sh` and `run_build_r44.sh` (`build_hyp.sh` in the container), `run_tools.sh` (`build_tools.sh`), `build_inputs.py hyp|tools`, `review_grep.sh`, `scope.py` (with `scope_rules.py`), `chunks.py`, `xsa_history.py`, `emb_setup.sh`, `index_build.py records|embed`. The calibration copies were made by an inline script that is not stored in any lane dir, so that no lane file names the seeded fixes.

Fix round after the tool review (20 Dec): skills loaded: programming (with references/python/README.md, references/testing/README.md and junk-classes.md, for the Python tools and their tests), qubes-code-quality repository guide references/repos/xen.md (for the Xen source reads behind the re-classing) 2026-12-20T20:33Z. This round writes no patch, commit message or submitted text, so the description skills are not needed.

Fix round (20 Dec), after the tool review in `R/XEN-WAVE-SETUP-20261219-rev/REVIEW.md`:
- Hosts: aws2, boot_id e8ad5338-df7d-4ce8-b79d-67546ebeb636 (tool edits, all pytest runs, the MSR call-chain search); aws, boot_id 01ef7bf1-d7c3-428f-b267-d98f2b13ad88 (scope and chunk reruns, the independent checks); perf3bm, boot_id 7824a2b8-eb42-41a8-83e8-a7c58072aefd, read only (`rpm -qa` and `rpm -ql` on the xen packages, to see which tools programs the package installs). `lab-capacity.sh 4` answered CAPACITY OK before the reruns.
- Pipeline: `scripts/scope.py` (NB reasons from the build's `xen/.config`, every compiled tools source from the compiler's `.d` files), `scripts/scope_rules.py` (the guest-reached rules), `scripts/chunks.py` (now with `--reclass`). I ran each change first in a scratch copy under `work/fixround/` and diffed it, then in the lane dir. `work/fixround/before/` keeps the pre-fix scope.tsv, tools-selection.tsv, chunks.tsv, coverage-check.txt, meta/scope-extra.tsv and scripts.
- Evidence: `fixround/` (checks.txt, the scope, chunk, tools-selection and scope-extra diffs, the refactor equivalence run, the old-code test run, the MSR call chains, and the scripts that made them). `CHANGES.md` maps each review item to its change and test.
