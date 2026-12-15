# Clarity judgement: mirage/shared-memory-ring#46

**Does the point come first?** Not quite. The first line names the fix ("unbounded loop and slot indexing bug") but doesn't say what a maintainer cares about: a hostile peer can make the unikernel allocate until it dies. The new opening says that in two sentences. `Fixes #45` stays.

**Are the decisive lines visible?** Yes. The four-line before/after block above the folds is right and should stay there. Its fence now has a `text` tag.

**Folds:** There are four folds (Back before/after, Front before/after). That's one more split than a reviewer needs, and each one buries its single decisive line under 10–20 lines of unrelated console tail: QubesDB rule updates, three identical "Ignored unknown ARP message" warnings, and the DNS/IP banner. Apply these changes:
- Merge into two folds: **Before (`main` 8278e6ea)** with the backend and frontend runs, and **After (PR 7b0bbbc2)** with the same two runs.
- In every run, keep steps 1–4 as they are: traffic before, injection, firewall state, traffic after.
- Cut each "Firewall console (tail)" at the marker. Keep only the "Connected to frontend/backend" line and the final crash or error lines (`Fatal error: allocation failure during minor GC` / `Aborted` / `solo5_abort()`, or the `Failure("Ring.Rpc...")` line). Add one line saying `[... boot and rule-sync log trimmed, see full file]`.
- Keep the four "Full file:" links.

**Stale or confusing details:**
- The traces say "lab host names removed", but `e2e-l6-sfw`, `e2e-l6-sbad`, `e2e-l6-smr-base` and `e2e-l6-smr-head` still appear, including in the `vm-kernels/...` paths. Either replace them with role names (`firewall`, `hostile-client`, `kernel-main`, `kernel-pr`) and say "VM names replaced with their roles", or drop the claim.
- The bare 120-character URL in the prose ("are in https://...") reads badly. It's now a Markdown link.
- There's a double blank line before "Full traces".

**Unanswered questions:** None beyond what the body already scopes. It says the block rings weren't fault-injected and that wraparound is covered only by unit tests (3/3). Both caveats stay.
