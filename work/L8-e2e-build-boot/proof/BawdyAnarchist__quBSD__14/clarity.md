# Clarity judgement: BawdyAnarchist/quBSD#14

SIMPLIFIED: the opening line ("Fixes the cross-boundary isolation bugs reported in #13 on top of f433e66 (preserving ...)") didn't say what breaks, and the evidence was a 160-word sentence. Now opens with the demonstrated impact (host root command execution, root-only host file read into the jail's Xephyr), shows the 9 decisive verbatim lines above the folds, then plainer change bullets.

Corrected a gap a maintainer would spot: TEST 3 (xephyr-xclip XI_RawKeyRelease) prints identical output on stock and PR, so the live run doesn't show that fix. The bullet now says so and points to the non-live tests and native compile.

Kept the whole-VM screenshot: it's the only visual proof that jailed GUI apps still render, which is the main user-facing regression risk. KSM state stays in the folded traces (enabled, functional test, no timing claims). Kept all test counts, the Linux/Xvfb .Xresources test, record link, both folds, the AI line.

Final body: BawdyAnarchist__quBSD__14.final-body.md (not PATCHed by this reviewer).
