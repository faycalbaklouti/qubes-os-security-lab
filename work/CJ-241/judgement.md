# CJ-241: clarity judgement, mirage/qubes-mirage-firewall#241 (Randomconv update)

Live state read 12:31 UTC: open, head 48746c8 (both commits signed/verified), one maintainer comment (palainp 09:27,
asks for Randomconv like mirage-tcpip), no reviews or inline comments. Nobody quoted the body, so it can be replaced.
CI on 48746c8: see bottom.

## planned-body.md
What a maintainer needs first: the bug (ports repeat after every boot) and the one-line fix, now via Randomconv. The
first two paragraphs do that and describe the code on the branch, not the history. The port table is the decisive
evidence and is visible; the harness output (2 lines) answers palainp's bias concern directly and is visible. Three
folds (main boots, PR boots + live rule change, build/versions): one per distinct run, kept.

Changed:
- Harness sentence: "shows why the modulo is avoided: `generate 2` plus `mod 64511`" read like a reference to an
  earlier revision the reader can't see. Now: "taking two random bytes `mod 64511` would make ports 1024-2048 twice as
  likely, while `Randomconv.int` spreads them evenly".
- Untested scope: added "or in a long-running session" and "The even spread comes from the harness only; the live
  captures show a handful of ports per boot and can't show it."
- #242 note: was symmetric but vague ("whichever is merged second"). Now says both touch the one line in
  `qubes-firewall.sha256`, either order works, the second then conflicts on that line, and we rebase it and push the
  rebuilt hash. Consistent with #242's own note.
- Build fold: removed our wrapper script, which leaked internal lab names (lane path, `Q-mirage`, and a builder image
  name containing an AI model name). Kept the build outputs (image id, both hashes) and a one-line podman command.

## reply.md
Draft was "Thanks, ..." plus a 60-word second sentence. Now three short sentences: done as suggested (with commit),
re-tested on bare metal (ports differ, traffic and rules work), proof link mentioning the harness. Disclosure line kept,
matching the body.

## Result
CI on 48746c8: both build (ubuntu-latest) jobs success (12:36 UTC). Body PATCHed 23866 chars, 3/3 folds balanced, disclosure last. Reply: https://github.com/mirage/qubes-mirage-firewall/pull/241#issuecomment-7651694789
