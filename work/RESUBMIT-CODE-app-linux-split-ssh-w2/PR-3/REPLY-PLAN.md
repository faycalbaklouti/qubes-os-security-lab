# Plan: the reply that goes with the revision of QubesOS/qubes-app-linux-split-ssh#3

Problem: DemiMarie asked on the PR, "Can you treat “file exists but cannot be read” as an error?" (https://github.com/QubesOS/qubes-app-linux-split-ssh/pull/3#issuecomment-7707738891), and on the issue called it "both an SELinux labeling but and an error-handling bug" (https://github.com/QubesOS/qubes-issues/issues/11396#issuecomment-7707753660). The reply says what the revision does about the first and asks her about the second.

Options:
A. Say it's done in one sentence, and stop. Leaves the labelling open without asking, so she may expect it in this PR.
B. Say it's done, with the one behaviour change she needs to know (the service fails and restarts until the file is fixed), then ask one direct question about the labelling: separate PR, and which of the two ways.
C. B plus an account of the tests and the proof. The PR body carries those (D5.2: no repeat of the body).

Choice: B. Round 1 of this item's council (PLAN.md, decision 4) already chose to leave the labelling out and ask: all three critics agreed, and GPT asked for "a direct question" (round-1 N11). D5.2 limits a revision reply to what changed and where; T4 asks with a question. No mention of Python: the scripts are POSIX sh (guide, section 2), and the reply answers the request, not the remark.

What the question offers, from DECISION.md ("The labelling part"): a file context for `/usr/lib/split-ssh` in qubes-core-agent-linux, or moving the helpers to `/usr/lib/qubes/`, which qubes-core-agent-selinux already labels `bin_t`. Not `SELinuxContext=` in the unit: it can't work while the script is `lib_t` (sepol-f44.txt).

Last line: `Written with AI assistance (...)` with the models of every step, taken from the council records once the shape round is done.
