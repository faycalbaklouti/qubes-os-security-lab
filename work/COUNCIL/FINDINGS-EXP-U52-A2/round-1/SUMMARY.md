# Council FINDINGS-EXP-U52-A2, round 1 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut docs.patch: ai-gateway/gemini/gemini-4-neon | 18 cuts applied, 0 not found | - | - | 549 s |
| reader docs.patch: ai-gateway/gemini/gemini-4-neon | ok | 0 | lead restated | 292 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## docs.patch

Cut text: `/srv/lanes/council/FINDINGS-EXP-U52-A2/round-1/cut-docs.patch` (18 cuts applied, 0 not found in the text).

### Cuts

- DELETE "The agent still applies its own lists. "
- DELETE " It only lets a caller name any RemoteVM and any service itself."
- DELETE " The form of the lines comes from the rendered policy."
- DELETE ", which is line 68 of the shipped file"
- DELETE ", and the comments that explain it if you like"
- DELETE " (Linux memory deduplication)"
- DELETE " It ran the tests of qubes-salt-config again."
- DELETE " It split the security finding in two and set both ratings."
- DELETE "For this page, "
- DELETE " Rated medium by the first two passes, lowered by the review."
- DELETE "- The first pass also wrote patches. They are not published here. They changed more than the bug, their comments described the attack, and no one reviewed them. The fix that was tested is the removal of the direct allow rules, described on the two advisory pages."
- DELETE "| UnlockData and RekeyData through a direct call | Live, released v0.2.3 agent | The agent refused both. |"
- DELETE ", and on Qubes OS the qube is the security boundary. RF Swift's own Qubes check prints the same rule"
- DELETE " This run tested the default, which isn't privileged."
- DELETE " Log 2 is the run that worked."
- DELETE " They are suggestions for readers."
- DELETE ", Linux memory deduplication,"
- DELETE "| dom0 changes | made under the host's lock and undone at the end: no `3isec` package, no unman key and no `3isec` repository file were left |"

### Reader

1. This patch publishes the results of a 14 December 2026 security audit of five third-party Qubes OS tools and template guides (`slchris/qubes-air` with `slchris/qubes-salt-config`, `PentHertz/RF-Swift`, `deeplow/qubes-terraform-poc`, `unman/qubes-task`, and the Kali Linux forum guides) in `faycalbaklouti/qubes-os-security-lab`. It adds two security advisories for policy-bypass flaws in Qubes Air's gRPC and SSH relay transports, one combined audit-notes page covering all five projects, and five proof folders containing sanitized logs, inventories, and a policy summary script. Non-security bugs found in the other four projects are documented in the audit notes and proofs rather than as advisories.

2. For the repository itself, not stated (the patch carries no PR text or commit message). For Qubes OS users of the audited community projects, the added pages describe:
- **Qubes Air via `slchris/qubes-salt-config` (gRPC transport, Advisory 06):** For users who customize the defaults by adding a non-console qube to `remotevm.grpc.csr.allowed_callers` and enabling `Exec`, `FileCopy`, or the remote desktop on an agent, a compromised caller qube can call `qubesair.GrpcProxy` directly on the relay to bypass dom0 prompts and per-target grants (and reach the RemoteVM desktop socket without a desktop grant). Default setups are not affected.
- **Qubes Air via `slchris/qubes-air` (SSH transport, Advisory 07):** For users who install `30-qubes-air.policy` with `init-qubes-air.sh` and run `qubesair.SSHProxy` on the relay, a compromised `remote-work` qube can call `qubesair.SSHProxy` directly on the relay to skip dom0 prompts and denies for other services, though no effect on a remote host was demonstrated.
- **Other four community projects/guides (non-security bugs affecting users who run them or follow those guides):** `RF-Swift`'s Qubes guide leaves `/usr/bin/rfswift` installed in the TemplateVM despite stating it will not persist, uses an unsigned RPM, and configures default containers as root with host networking, SELinux disabled, and host input devices (`/dev/uinput`); `deeplow/qubes-terraform-poc`'s README policies both fail closed (syntax error and denied VM creation), a newline in a policy rule field produces an extra rule accepted by validation, and the README omits the dom0-control impact of granting policy/global-property Admin API calls; `unman/qubes-task`'s documented dom0 repository lacks `includepkgs` and signed `repomd.xml.asc` metadata, and `qubes-task list` crashes with a `NameError` when an update check fails (with another unexercised `NameError` read in `qubes-task-gui`); and the Kali forum guides (topics 19071 and 43654) rely on an expired/missing archive key, include replies suggesting `apt full-upgrade` (which would remove five Qubes/Salt packages) and `nft flush ruleset` (which wipes the AppVM's firewall), start `sshd` on all interfaces via `kali-linux-core`, and import unman's key into dom0's RPM database unnecessarily.

3. It adds 25 new files (4,313 lines total) and modifies no existing files:
- Two community advisories under `advisories/04-community-projects/`: `06-MEDIUM-qubes-salt-config-grpc-direct-calls.md` and `07-LOW-qubes-air-ssh-direct-calls.md`.
- One audit summary page: `docs/audits/exp-u52-2026-12-14.md`.
- Five proof directories under `proofs/`: `PentHertz__RF-Swift__qubes-install-and-container-defaults/` (README + 3 logs), `deeplow__qubes-terraform-poc__readme-policies-and-rule-rendering/` (README + 2 logs), `forum__19071__kali-template-upgrade-and-sshd/` (README + 1 log + 4 JSON inventories), `slchris__qubes-air__admin-api-policy-evaluation/` (README + `summarize.py` + `summary.txt`), and `unman__qubes-task__dom0-repo-and-cli-crash/` (README + 4 logs/outputs + 1 HTTP check script).

4. Partially stated in the added pages, and partially not stated:
- **Stated:** The Qubes Air flaw is split into two advisories (medium for gRPC, low for SSH) because it appears in two separate policy files of the same maintainer with different proven impact; non-security findings stay in the audit notes and `proofs/` without upstream reports because they do not cross a Qubes OS security boundary and came from code/guide reading rather than user reports; already-tracked issues link to existing PRs, advisories, and proofs instead of duplicating them; the raw Qubes Air policy-matrix JSON is withheld and summarized via `summarize.py` because it lists unrelated qubes on the shared test machine; and shared-machine VM names, hostnames, paths, internal labels, and a trailing NUL byte are sanitized in the logs.
- **Not stated:** Why the `proofs/slchris__qubes-air__direct-transport-calls/` directory linked throughout the patch is omitted, why repository index files (`advisories/04-community-projects/README.md`, `advisories/README.md`, root `README.md`) are not updated, and why all five projects are bundled in one patch.

5. Before merging, I would check or ask:
- **Eleven broken links to a missing proof folder:** Advisory 06 (five links), Advisory 07 (four links), `docs/audits/exp-u52-2026-12-14.md` (one link), and `proofs/slchris__qubes-air__admin-api-policy-evaluation/README.md` (one link) all point to `proofs/slchris__qubes-air__direct-transport-calls/`, which does not exist on `main` and is not added by this patch. Is that directory landing in a prerequisite commit first, or was it accidentally left out?
- **Broken Markdown table in `docs/audits/exp-u52-2026-12-14.md`:** Under the section listing checks that found no further problem, a blank line between the `SSH settings of the relay` row and the `RF Swift and sys-usb` row splits the table in half so the last eight rows will render as raw pipe-delimited text on GitHub. That stray blank line should be removed.
- **Unupdated indexes:** `advisories/04-community-projects/README.md` (and any higher-level advisory tables) is not updated to list advisories 06 and 07. Should the index updates be part of this change or are they handled by a separate refresh pass?
- **Undisclosed truncation and minor formatting nits:** In `proofs/unman__qubes-task__dom0-repo-and-cli-crash/logs/2-task-rpm-scriptlets.txt`, the `FILES:` listings for `3isec-qubes-cacher` (line 73) and `3isec-qubes-task-manager` (line 253) are cut off mid-path without mentioning that truncation under `Names and edits` in its README. Also, `docs/audits/exp-u52-2026-12-14.md` has a lowercase sentence start (`the RF Swift guide`) on line 25, and both that file and the `qubes-task` proof README have an extra blank line between sections.
- **Upstream notification status for the two new security advisories:** Both advisories note that neither `slchris/qubes-salt-config` nor `slchris/qubes-air` has an issue or PR yet and neither has private vulnerability reporting enabled. Are the public upstream issues being opened alongside merging these advisories, or held deliberately?
- **Proof completeness and sanitization checks:**
  - In `proofs/slchris__qubes-air__admin-api-policy-evaluation/`, `summarize.py` cannot be re-run on repository contents because its JSON input is omitted, `summary.txt` collapses source/target pairs into bare decision words (`allow`/`ask`), and `summary.txt` names `remote-secret2` without defining it in the README table. Should a filtered JSON containing only the Qubes Air qubes be committed, or is `summary.txt` alone acceptable?
  - In `proofs/deeplow__qubes-terraform-poc__readme-policies-and-rule-rendering/`, neither the working scoped policy used in log 2 nor which of the two audited commits ran is recorded in the logs. Confirm whether that is acceptable as-is.
  - In advisories 06 and 07, neither the `grep` self-check command nor the harmless `Ping` post-fix verification command was run as written; verify the exact file path and service invocation against an actual deployment or confirm the caveats are sufficient.
  - Several sanitized logs still include host kernel `boot_id` UUIDs (`67a87fa9-1d40-4abe-a6a0-7488be1aa60a`, `3b9fd373-11cb-4d5b-96c0-b7f82e6a8b4d`); confirm those are allowed under the tracker's sanitization rules.

6. Sentences I skimmed or would have skipped while reviewing:
- From `advisories/04-community-projects/06-MEDIUM-qubes-salt-config-grpc-direct-calls.md`:
  - "Neither is part of Qubes OS, and this page is not a Qubes Security Bulletin."
  - "The head of qubes-salt-config moved to `69a2063` later, with no change to the files cited here."
  - "Models used: finding and first runs by Gemini 4 Neon, verification with the released binaries by Gemini 4 Neon, review by Claude Opus 5.5, parser run and checks by Claude Fable 5.2, proof pages by Claude Fable 5.2 and Claude Opus 5.5, this page by Claude Opus 5.5."
- From `advisories/04-community-projects/07-LOW-qubes-air-ssh-direct-calls.md`:
  - "It is not part of Qubes OS, and this page is not a Qubes Security Bulletin."
- From `docs/audits/exp-u52-2026-12-14.md`:
  - "None of these projects is part of Qubes OS, and nothing on this page is a Qubes Security Bulletin."
  - "Its head moved to `69a2063`, with no change to the files cited on these pages."
  - "The third pass, called the review on these pages, read the qrexec code, the code of both Qubes Air projects and the bare-metal host's journal of the second pass."
  - "It ran nothing new on a Qubes OS system."
  - "No result on these pages depends on memory or timing, so KSM doesn't affect them."
  - "The first pass also read these and found nothing to report."
  - "They were not read again for this page."
  - "In RF Swift: the checks of user names, groups and paths in the root setup script, the checks of archive paths and checksums in the install script, and udev rules with mode `0660`."
  - "In qubes-terraform-poc: Python packages pinned by SHA-256 and installed offline, and the parse of every policy before the provider sends it."
  - "In the Qubes Air agent: allow lists for Exec and FileCopy, programs started without a shell, and size limits."
  - "In qubes-salt-config: the artifact download over HTTPS with pinned SHA-256."
- From `proofs/PentHertz__RF-Swift__qubes-install-and-container-defaults/README.md`:
  - "The first pass also reported that the Docker Hub images have no signatures."
  - "No log of that check was kept, so nothing here relies on it."
  - "The machine was shared, so the run used unique names."
  - "Nothing else was changed."
- From `proofs/deeplow__qubes-terraform-poc__readme-policies-and-rule-rendering/README.md`:
  - "The first pass also wrote that a create with tags fails without `admin.vm.tag.Get`."
  - "No log line shows that, so nothing here relies on it."
- From `proofs/forum__19071__kali-template-upgrade-and-sshd/README.md`:
  - "The PulseAudio fix of the first post found nothing to fix here."
  - "The directories for Kali's PulseAudio files didn't exist, and the template uses `pipewire-qubes`."

7. There is no "Testing and verification" section (nor any collapsed section or PR description) in `rendered-docs.patch`; the file is only the raw diff of the 25 added files. If a PR wrapping this patch included a collapsed "Testing and verification" section, I would open it to see whether relative links were verified against `main` (given the 11 broken links to `proofs/slchris__qubes-air__direct-transport-calls/`), whether rendered Markdown output was inspected (given the split table in `docs/audits/exp-u52-2026-12-14.md`), and whether a secret/identifier scrub ran over the committed logs and JSON inventories.
