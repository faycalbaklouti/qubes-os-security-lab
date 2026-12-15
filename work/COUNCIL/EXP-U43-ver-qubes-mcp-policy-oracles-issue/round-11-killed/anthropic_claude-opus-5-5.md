BLOCKING: none

NON-BLOCKING:
- W1/T1, paragraph 1: "Two Qubes services that run in dom0 answer a call for a missing name with exit 0." The reader doesn't learn which two services these are until the code block in paragraph 3. | Replace with: "Two Qubes services that run in dom0, `qubes.GetDate` and `qubes.Notifications`, answer a call for a missing name with exit 0." This keeps W11 at two identifiers.
- W9, second fold: "a first rule change left the hub call and the notification calls as before". "The hub call" could mean a call made to the hub as the target, and the next sentence uses the hub exactly that way. | Replace with: "a first rule change left the hub's date calls and the notification calls as before".
- I checked the cited lines against `9bf3b7d`. These all match the text: policy L51-53, L59-62, L65, L73, L76, L105, L387-388, L398, L601, L610-612, L621-623 and L648-649; README L38-40, L97-98 and L99-105; CHANGELOG L96-98. Both paragraph 1 and the README describe the existing name tests as "four". The 0/126 table matches both traces, and the reason given for each of the four failing tests matches `check-policy-tests.txt`. | No change.
- The style check has 0 FAIL. Its one WARN (S6) is on the `Models used:` line, which has a fixed form. | No change.

CHOICE: Keep the two options and the single closing question ("Which behaviour do you want for each service?") with no recommendation. The project's design document says trust-model rules must not change "without the operator's sign-off" (`CLAUDE.md:14`). The prototype also breaks two things the maintainer enforces with tests and comments. It needs the A0 denies that "sit above every allow" (policy L51-53) to move. It also needs a rule with a source outside AI space, which `test_sources_are_ours` exists to forbid. The maintainer is likely to settle the two services differently, because the notification case only reverses one 1.1.0 rule. The date case has costs outside AI space. So the "settle separately" sentence should stay.

VERDICT: ready after the non-blocking changes
