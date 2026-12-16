# Council RESUBMIT-V3-Whonix-kloak-PR-60-body, round 1 (prose, Whonix/kloak), author Claude Opus 5.5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 8 cuts applied, 0 not found | - | - | 38 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 35 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-Whonix-kloak-PR-60-body/round-1/cut-body.md` (8 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "When kloak starts on a Wayland session, a newline in the compositor's runtime dir or socket name adds an extra `NAME=value` line to the environment that `kloak.service` starts kloak with." WITH "On Wayland, a newline in the compositor's runtime dir or socket name adds a `NAME=value` line to kloak's startup environment."
- REPLACE "The cause is in `find_wl_compositor`. It writes the chosen pair to `/run/kloak_wl_compositor_data`, which the service reads as an `EnvironmentFile`. It also accepted any non-empty runtime dir and any socket name starting with `wayland-`." WITH "`find_wl_compositor` accepted any non-empty runtime dir and any socket name starting with `wayland-`. It writes the pair to `/run/kloak_wl_compositor_data`. `kloak.service` reads that file as an `EnvironmentFile`."
- REPLACE "With this change, the scanner only keeps" WITH "The scanner now keeps only"
- REPLACE "It skips other entries the same way it skips other unusable candidates, and it goes on to the next socket." WITH "It silently skips other entries and scans the next socket."
- REPLACE "I used an allow-list because it is simpler than following systemd's `EnvironmentFile` quoting rules." WITH "An allow-list is simpler than following systemd's `EnvironmentFile` quoting rules."
- REPLACE "One limitation: socket names outside the allow-list, such as `wayland-seat@1`, are now skipped too." WITH "This also skips socket names like `wayland-seat@1`."
- REPLACE "With the real labwc, both alone and running next to both hostile sockets," WITH "With real labwc alone or alongside both hostile sockets,"
- REPLACE "I didn't test a physical keyboard, VT switching or multi-seat; a uinput keyboard stood in for real hardware." WITH "I used a uinput keyboard. I didn't test a physical keyboard, VT switching or multi-seat."

### Reader

1. This fixes a way for a Wayland compositor's runtime directory or socket name to introduce extra environment variables when kloak starts. The scanner now accepts a narrower set of paths and socket names.

2. On Wayland, a newline in either value can turn part of it into a separate environment assignment for `kloak.service`. Who can supply those values and what privileges they gain, if any, are not stated.

3. The scanner accepts only absolute runtime paths and `wayland-` socket names that match the specified character sets. It skips rejected entries and continues scanning.

4. An allow-list avoids having to implement systemd's quoting rules. The known compositors use names that fit the restriction.

5. I'd check whether any supported setup uses a custom socket name or runtime path that the new rules reject. I'd also check that the scanner still finds a valid socket after rejecting an invalid one.

6. “Written with AI assistance: AI models found the bug, wrote the patch and this text, and ran the tests, with no step checked by hand.”

7. Yes. I'd want to see that the extra assignment disappears from the service's actual environment and that kloak still starts normally under Wayland.
