# IF2 triage: VM-side (qubes-core-agent-linux, qubes-linux-utils, templates)

Searched 2026-12-12 23:40Z: open QubesOS/qubes-issues with `affects-4.3` and labels C: core / C: templates / C: Fedora / C: Debian/Ubuntu,
plus keyword searches (qvm-copy, qvm-move, qvm-open-in-dvm, bind-dirs, qubes.Filecopy, xdg-open, ...). Issues opened by
faycalbaklouti and dom0/admin-side issues were left out. Timelines were read for linked PRs, commits and recent "working on it" notes.

| Issue | Reporter | Decision | Reason |
|---|---|---|---|
| QubesOS/qubes-issues#10621 Filecopy GUI does not surface qubes-fs-tree-check errors | rustybird | **doable, fixed (claimed IF2)** | No PR, no assignee, exact steps. Reproduced in the lab through Thunar. Fix in qubes-core-agent-linux `qvm-copy-to-vm.gnome`. |
| QubesOS/qubes-issues#10936 dom0 qvm-copy-to-vm fails with incorrect error (link has been severed) | unman | **doable, fixed (claimed IF2)** | No PR, no comments. Reproduced from dom0: the error names the symlink's target, not the link. Fix in qubes-linux-utils `qrexec-lib/unpack.c`. |
| QubesOS/qubes-issues#8807 qvm-copy should fail with an attention-grabbing message | UndeadDevel | skip (for now) | Console wording/formatting choice (marmarek suggested an ERROR prefix or bold); related to #10621 but a separate UX decision. |
| QubesOS/qubes-issues#11085 zenity not pulled in by qubes-core-agent-thunar on minimal templates | emanruse | skip | Open disagreement on whether to add a zenity dependency to minimal templates (design decision). |
| QubesOS/qubes-issues#10384 qubes.WaitForSession error when called as root | ArrayBolt3 | skip | ben-grande asked why the caller uses root; the fix belongs to the (dom0-side) caller, not yet diagnosed. |
| QubesOS/qubes-issues#10643 qubes-firewall fails with "Interrupted system call" | marmarek | skip | Firewall code with other work in flight (QubesOS/qubes-core-agent-linux#680 open for #10859; lane L1b on #11352); PR #644 for it was closed unmerged. |
| QubesOS/qubes-issues#10859 qubes-firewall stop throws an error | unman | skip | Open PR QubesOS/qubes-core-agent-linux#680. |
| QubesOS/qubes-issues#11352 stopping qubes-firewall.service deletes enforcement tables | emanruse | skip | Being handled by lane L1b (judge-queue item L1b-i5-firewall-stop-11352). |
| QubesOS/qubes-issues#9657 Move to a new disposable deletes the files | UndeadDevel | skip | Open PRs QubesOS/qubes-core-qrexec#250 and QubesOS/qubes-core-admin#926. |
| QubesOS/qubes-issues#11269 qubes-open with regex metacharacters | Atrate | skip | Reporter is actively working on it with ben-grande (comments on 2026-12-10). |
| QubesOS/qubes-issues#10653 usr-lib-modules.mount fails to unmount at shutdown | ArrayBolt3 | skip | Reporter: no user-visible effect, filed for tracking (P: minor). Low value for a PR. |
| QubesOS/qubes-issues#10300 DispVM console login prompt prefilled with control sequences | ArrayBolt3 | skip | Terminal replies to queued cursor-position queries; needs diagnosis across getty/console, not a small agent fix. |
| QubesOS/qubes-issues#11040 Thunar "Open in other qube" is ambiguous | parulin | skip | Menu wording decision for maintainers/UX. |
| QubesOS/qubes-issues#10599 systemd timers with Persistent=true in AppVMs | rustybird | skip | Needs a design decision on where per-AppVM timer stamps live. |
| QubesOS/qubes-issues#9435 XDG_CURRENT_DESKTOP=X-QUBES breaks Electron Safe Storage | DemiMarie | skip | marmarek considers it an Electron bug; no clear reproduction. |
| QubesOS/qubes-issues#11218 apt preference pins remain after Debian release upgrade | tabs-are-better-than-spaces | skip | Template build/docs question; the pin file does not come from these repos. |
| QubesOS/qubes-issues#11055 eval-based argument parsing in qubes.Backup/Restore | iasds | skip | Only dom0 (trusted) calls these services; code-analysis report, maintainers discussing a redesign. |
| QubesOS/qubes-issues#10575 debian-13-minimal locale warnings | Euwiiwueir | skip | Template/packaging question tracked with #4889. |
| QubesOS/qubes-issues#10392 permission warning when updating Debian 13 | andrewdavidwong | skip | Not diagnosed (salt update path); out of the two-fix budget. |
| QubesOS/qubes-issues#7487 Dolphin/KDE file associations | Rudd-O | skip | Fixed upstream in kservice 6.29 per the thread. |
| QubesOS/qubes-issues#11163, #11187, #11000 | various | skip | qubes-core-qrexec / gui-agent code, outside this lane's repos. |
| QubesOS/qubes-issues#10443 qubes.WaitForSession processes accumulate with preloaded disposables | Atrate | skip | Active discussion, dom0/admin side. |
