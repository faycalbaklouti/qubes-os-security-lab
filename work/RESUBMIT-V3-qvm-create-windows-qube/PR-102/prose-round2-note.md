# Note for the cut critic, round 2

The text is the result of round 1. One rule it doesn't meet yet: the bold "Testing and verification" fold of a PR body
holds three to five plain sentences (the user's standard of 15 Dec). It has eight. Please bring it to five or fewer by
deleting or merging sentences, with shorter text. It must still say: where it ran (bare-metal Qubes OS 4.3.2 dom0, as
root, with Fedora 44 and Debian 13 default templates), that the clone came from local mirrors with and without one
unsigned commit because the qubes had no internet, that `master` installed the modified program while this branch
installed nothing with either template and that reverting the fix brought `master`'s result back, that with the
upstream mirror this branch showed Marek's signature on `3da35c5` and installed an exact copy of the upstream program,
what wasn't tested, and the proof link.

Keep "I observed" in the first paragraph: it is the "what was shown" part of the security grounds.
