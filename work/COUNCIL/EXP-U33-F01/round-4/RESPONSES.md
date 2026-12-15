# Responses to council round 4 (mail), EXP-U33-F01

Round 4 reviewed `inputs/mail-r4.txt`, written by Claude Fable 5.2 and revised by Claude Opus 5.5. Only Gemini 4 Neon returned a review (1 blocking, 5 non-blocking points). GPT 6.3 Astra ended after its opening line without any of the requested sections (92 s), and Gemini 4 Carbon timed out after 900 s with only its opening line. So round 4 is incomplete, not clean, and its single blocking point is answered here. Claude Opus 5.5 wrote these answers and the round-5 artifact `mail-r5.txt` (sha256 `83d9d1f0539b69942072cfd23bf8f0d4f721d26d0a5d9356cb1db6c8d1942616`). Round 5 runs on those bytes with the same three critics (GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon; Claude critics stay out because a Claude model wrote the text).

Size: `style-check --kind mail` counts 1,155 visible words in round 4 and 1,153 in round 5. Mechanical check on `mail-r5.txt`: 0 failures, 1 warning (S6 on the `Models used:` line, see below). Lines over 72 columns: the Subject header, the two verbatim REGION lines, the URL of [1] and the `Models used:` line.

## Gemini 4 Neon

Blocking

1. The Driver Verifier sentence followed the disk and resize checks, so it read as if those ran under Driver Verifier too. Fixed: it now follows the result of the `sector-size` test, which is the only test that logs 11 and 12 ran: "The write landed complete at 1 MiB, with nothing at 8 MiB. With Driver Verifier on xenvbd.sys, the same test gave the same result twice." The disk, resize and system-disk checks come after it and say nothing about Driver Verifier, which matches logs 05 and 10 (Driver Verifier off). The README table row says the same ("The test of run 4 with Driver Verifier (standard flags) on `xenvbd.sys` | Same result as run 4, in two runs").

Non-blocking

- Change 1 named "the two sector sizes" without introducing the second key. Fixed: "Read "sector-size" and "physical-sector-size" once, when the disk first connects, ...". `FrontendReadDiskInfo()` at master reads both keys and "sectors" (frontend.c:867-873).
- Six `Models used:` lines. Fixed: one `Models used:` line that names each step once with every model that did part of it, as AGENTS.md rule 4 asks ("one plain line before `Written with AI assistance.`"). The checker's S6 warning on it comes from that single-line form and stays; the line is 359 columns, which a plain-text mail carries as one long line. "test programs" is added to Claude Opus 5.5's steps, as on the proof page.
- Change 3 said "a request whose overrun stays inside its last page", which misses the bounce case. Fixed: "That check misses an overrun that ends inside a request's last segment." The segment covers both paths: on the grant path it is the guest page, whose entry length is compared with `*SectorsNow` only in `ASSERT3U` (ring.c:748-752); on the bounce path it is the bounce page, which `Mdl->ByteCount` fills only in part while the segment covers `*SectorsNow` sectors (ring.c:762-797, 813-815). The new subject is two words.
- Change 2's first sentence had four comma insertions. Fixed: "In TargetReadWrite(), fail the SRB as an invalid request when its blocks need more bytes at the current sector size than its data buffer has. This check fits next to the extent check."
- The partial-build paragraph had a nine-word subject and a cleft. Fixed: "Without change 1, two test builds failed the requests that Windows still sized in 512-byte blocks." and "So the disk stays usable only with change 1."

Choice: the critic confirms the mail's design for change 1 (a lifetime latch with a warning, as in ff333379afaa and Linux blkfront) and the report-without-patch format (msg00075, SUPPORT.md lines 559-563). Kept.

## GPT 6.3 Astra

No review: the critic stopped after one routing sentence, without BLOCKING, NON-BLOCKING or VERDICT. Round 5 asks it again on the revised text.

## Gemini 4 Carbon

No review: the critic timed out after 900 s with one routing sentence. Round 5 asks it again on the revised text.

## Two changes of my own in round 5

- "Logs, scripts and the build output are here" now says "the build log": the proof folder holds `logs/build.log` and no driver binaries.
- D6 check 9 (every claim on the linked page) found one claim missing from the proof page: the mail says the connection-time gate would take a new size again "after suspend and resume or D3". The code supports it: `TargetD0ToD3()` sets the frontend to `XENVBD_CLOSED` (target.c:1460), and `TargetD3ToD0()` sets `XENVBD_ENABLED` (target.c:1416), which passes through `FrontendPrepare()` and `XENVBD_PREPARED` (frontend.c:1447-1452). The README now says the frontend passes through that state "after suspend and resume and on each return from D3 to D0".
