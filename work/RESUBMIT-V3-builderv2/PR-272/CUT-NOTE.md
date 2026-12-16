# Note for the cut

- The bold "Testing and verification" fold must hold three to five plain sentences (rule of 15 Dec). The draft's fold has seven. Shorten or merge them to five at most, keeping each result: where it ran; with `main` the extra entry is signed (rc=0) and with the change the sign stage fails (rc=1); normal use is unchanged (dummy-psu signs, sign again and publish exit 0, 10 of 10 RPMs verify); the new test fails on `main` and passes with the fix; no run with a Qubes disposable as executor; the proof link.
- This repository's merged PR bodies have a median of 20 visible words (p90 65). The draft's visible part has about 200.
- These stay: sentence 1 (what breaks), the cause, which names are refused and what the script prints, why the check runs before the hashing loop, why listed files don't have to exist, the `Fixes` line and the last line.
