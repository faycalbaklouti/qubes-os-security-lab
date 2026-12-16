Context for the shape review (Kicksecure/open-link-confirmation#6 revision).
- Base: master 064fb33. Final tree: see TREE.txt. One commit, one file, +19/-1.
- The previous PR head 8342bc55 had +24/-1: a new function reject_option_like_input() with one caller and a `--` in qubes_redirect(); both are gone.
- The repository keeps tests in org-ai-assisted/dist-ai (its AGENTS.md), so the PR has no test commit. The dist-ai suite passes on base and on this tree (63/63, 5/5, 1/1).
- Shape checker WARNs prod-copy/same-stmt: the title/msg/question/button + generic_gui_message.py "error" block is how each error site in this script builds its dialog (blockquote line: 4 places on base, 5 on head; error dialogs: 8 on base, 9 on head). There is no dialog helper to reuse.
