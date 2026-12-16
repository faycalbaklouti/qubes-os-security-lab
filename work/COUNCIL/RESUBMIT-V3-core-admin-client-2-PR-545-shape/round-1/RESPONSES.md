# Responses, shape round 1, PR 545 (VERDICT: shrink)

BLOCKING
1. test_032_extract_terminated tests the flag, not the exit status. Accepted, removed with its "import subprocess". The terminate condition in cleanup_tar2() stays (the production hunk is unchanged, tree of the fix commit 8f45f6b5); it no longer has its own test, which the PR's testing spoiler states.
NON-BLOCKING points confirm the production diff (owner, no duplicate computation, helpers reused, nothing beyond the bug). Accepted.
Tree reviewed: f0772903 (shrink). New tree: 00e97786f274ffc44ec1f58fa4b49ca8b2bc3360, checked in shape round 2.
