# Page 35, round 2 (prose): responses (author Claude Opus 5.5)

The cut pass and the reader test were done by GPT 6.3 Astra. Every cut is answered below. Cuts were applied to the page with the round's own wording unless marked otherwise.

## Cuts

0. Rejected: DELETE "To recover, restart the agent in the qube with `systemctl --user restart qubes-notification-agent.service`.". The lead must say what to do, and for the crash that is the restart command.
1. Rejected: DELETE "They are still worth fixing: all three components are installed by default in Qubes OS 4.3.2, and a single rejected notification is enoug...". The brief asks each page to say why it is still worth fixing.
2. Rejected: REPLACE "The agent hit a literal `todo!()` panic whenever dom0 rejected a notification, for example a vendor category containing `-` or digits, su...". As in round 1: the section is where readers look for the exact trigger, so "literal" and the example stay.
3. Accepted: DELETE "The proxy in dom0 doesn't limit notifications in flight per qube.".
4. Accepted with a change: REPLACE "A replaced notification that gets a reused ID made it panic with a mock host daemon. This was not shown with `xfce4-notifyd`.", applied as "Reusing an ID for a replaced notification made the proxy panic with a mock host daemon. This wasn't shown with `xfce4-notifyd`.". "panic" stays, which is what the mock-daemon test showed; "crashed" is less exact.
5. Accepted: REPLACE "The fix lets each qube have at most `8` notifications waiting for dom0's notification daemon, and the proxy reads no more from that qube ...".
6. Rejected: DELETE "So turning audio off in dom0 doesn't trigger the fallback.". The sentence says what the trace result means; the section should stand on its own for readers who arrive through its heading.
7. Accepted: REPLACE "It also leaves a dangling QubesDB watch pointer when the module unloads, a heap use-after-free under ASan.".
8. Accepted: REPLACE "Notification agent: `notification-proxy-client.rs` hit a literal `todo!()` panic on `ReplyMessage::UnknownError`.".
9. Rejected: REPLACE "The tested packages were". The cut leaves a fragment (S6).
10. Rejected: REPLACE "A separate check tested these GUI-agent, audio and notification bugs for cross-qube control of an instruction pointer (`PC`) on Qubes OS ...". The page doesn't speak as "we", as in round 1.
11. Rejected: REPLACE "To re-run it from a clone of this repository:". "a repository clone" stacks two nouns, and pages 28, 30 and 34 use the same sentence before this kind of command.
12. Rejected: REPLACE "Three items were excluded: an unproven D-Bus ordering claim in the notification proxy, a refuted claim that `rpm-sequoia` on Fedora 41 pa...". A label with a colon and a stacked possessive ("the notification proxy's unproven D-Bus ordering claim"); the sentence reads more easily.

## Reader

The reader restated the lead. Answer 5: (a) The final notification series was verified in containers, and the live run used the round-1 binary, as the page says; no live run of the final series is recorded (follow-up in SUMMARY.md). (b) The PipeWire tests: the PipeWire build summary lists a test where the ignored property created vchans for domain 0, and an ASan use-after-free in `qdb_cb` after unload and after a failed init, both clean after the fix. The page now also says that an invalid property makes the module fail to load instead of using dom0, from the same summary. (c) The expiry fix: in the Rust build summary's test, a genuine GnuPG 2.4 signature valid for one day failed as `SignatureExpired` one hour after it was made, and a never-expiring one failed too; after the fix it is accepted until one day after creation. The rpm-oxide section now says this. (d) The rpm-oxide row cited marmarek's request on qubes-vmm-xen#230 without saying what it was; it now says that he asked there that we not send minor pull requests.

## Other changes after this round

The two facts and the clearer upstream row under answer 5. Round 3 reviews the result.
