# QubesOS/qubes-core-admin#1042: the #1044 rule, held after plan round 3

Written by Claude Opus 5.5 (lane RESUBMIT-V3-core-admin-3) on 18 Dec 2026 at 00:15 UTC, for the orchestrator's resume of 17 Dec 22:55 UTC (notes/RESUME-RESUBMIT-V3-core-admin-3-1044-rule-20261217.md).

## The answer: yes, revision c99659fd's write can raise for one qube

The write is `block_in_netvm(old netvm, saved addresses)` in `on_property_set_netvm()`. It catches `qubesdb.Error` around `untrusted_qdb` and `reload_firewall_for_vm(vm, blocked_addresses=...)`. The orchestrator's cases, checked against main fb2b66d8 and the branch (net.py line numbers are the branch's, the others main's):

| Case | Can the write raise? | Code path |
|---|---|---|
| QubesDB of the old net qube not reachable | No. A failed connect makes `untrusted_qdb` return None, and `rm` and `write` raise `qubesdb.Error` (a RuntimeError subclass, `DisconnectedError` on EPIPE), which is caught | qubesvm.py:1203-1213, net.py:504-519; qubes-core-qubesdb python/qubesdb.c:442-458, 580-595 |
| QubesDB of the new net qube not reachable | Nothing to catch: the write goes only to the old net qube | net.py:686-688 |
| Old net qube stopped | No write: the pre-set snapshot needs the old net qube running | net.py:655-661 |
| Old net qube paused | No new error: libvirt counts a paused qube as running, and the write goes to its dom0 QubesDB daemon like main's own writes in the handler (net.py:690-691) | qubesvm.py:3065-3083 |
| Old net qube being removed | Can't happen: qubesd refuses to remove a net qube a qube or default_netvm uses, and the setter doesn't yield between the events | app.py:1966-1993 |
| The qube starting or stopping | No new error: the write uses the saved addresses, not the qube's state | net.py:655-661 |
| Another qube behind the old net qube with the same (manually set) address | **Yes.** The shared-address check calls `other.is_running()`, which asks libvirt when qubesd has no cached state for that qube (after a failed kill) and raises `libvirtError` when the connection can't be reopened | net.py:540-547, qubesvm.py:2128-2139, app.py:63-105 |

Such an error would skip the rest of that qube's set handler, including the attach to its new net qube. In a default_netvm change it would also stop `Qubes.on_property_set_default_netvm()` for the later qubes. #1044's queued catch would cover the loop but not the skipped attach, and #1044 is a draft. The binding's EINTR maps to `OSError`, which isn't caught, and no case of it in qubesd is known. It stays out.

## What this lane did (not queued)

Branch `rev-c-1042` on main fb2b66d8, tree 3d32d322a2ba27ec17bb633204e365ca2601b4ef (bundle qubes-core-admin-1042-rev-c.bundle, sha256 af1515f7...), author faycalbaklouti, unsigned:
- fix 92df3379 "Block a qube's address in the netvm it leaves": `block_in_netvm()` also catches `libvirt.libvirtError` and logs it with the existing warning, as `on_domain_started_net()` does for per-qube network errors. Docstring and commit message say why. `qubes/vm/mix/net.py` +59 -5 (was +58 -5).
- tests 8425caef: new `test_213_default_netvm_change_firewall` in `qubes/tests/app.py`, with the real `qubes.Qubes` app as in test_208 and test_209 (the `TestApp` of the net tests has no default_netvm handlers). The template stays on netvm1 with the first client's address, and its `is_running()` raises `libvirtError`. `app.default_netvm = netvm2` completes with a warning on that client, attaches both clients and writes exactly the drop-all entries for the second client. To stay under the 120-line test limit, our own tests were compacted without dropping a check: one unneeded patch removed, two identical assertions sharing a dict, and three patches shortened to one line.
- `git diff --shortstat fb2b66d8`: c99659fd 2 files changed, 200 insertions(+), 5 deletions(-); now 3 files changed, 227 insertions(+), 5 deletions(-).
- Unit arms in the CI container (`unit/`): the branch 19 passed, 1 skipped. With c99659fd's fix, test_213 fails on the `libvirtError` (that is the new line reverted). With main's code, test_213 ("no logs of level WARNING"), test_147 and test_181 fail.
- Full CI per commit (`ci/`): both commits show main's 50 container-only failing IDs, with 1072 and 1076 passed. pylint 10.00/10, mypy and black clean. style-check: both commit messages 0/0; shape 0 failures, WARN size (64) and WARN test-ratio (120 test code lines for 36 non-test).
- Test package qubes-core-dom0-4.3.53-2.r1044 (v4.3.53 plus fix 92df3379, sha256 52581902...) built on aws2, `rpm-build.txt`. No live run yet.

## Why it is held

The plan council (RESUBMIT-V3-core-admin-3-PR-1042-rule1044-plan, GPT 6.3 Astra, rounds 1-3) kept option A in all three rounds, but round 3 still blocks on one point. It is about the pre-set snapshot that c99659fd already has, not about the new catch. Take a halted client whose old net qube is unknown to libvirt: a failed lookup isn't cached, so the branch asks libvirt twice (the pre-set probe, then main's `oldvalue.is_running()` in the set handler), where main asks once. If libvirt fails on exactly the second call, main completes, while the branch stops after the new default is stored. My assessment: that needs libvirt to start failing between two calls inside one synchronous property set, for a net qube that isn't running, so only a mock reaches it (qubes-code-quality C3.8 (d)). A scratch run (`scratch-window.py`, uncommitted) showed that main also stops its loop at that line once a second lookup fails. The council allows no fourth round.

## Ways forward (the orchestrator's decision)

1. Accept the C3.8 (d) rejection. Then: round 3's accepted wording (docstring and test comment), a patch round and a shape round on the final tree, the live run on perf2bm (N1: two running clients switch the default, N2: a paused client, F1: libvirt stopped after a failed kill of the sharing qube, comparing the previous and the new package), the body through prose_writer.py and its cut round, and the updated queue item with `"priority": "maintainer"`. perf2bm had its lock free, only dom0 running and KSM off at 23:51 UTC. aws3, aws4 and e2e1 didn't answer ssh.
2. Remove the extra lookup: pre-set saves only the addresses and skips the snapshot when the current netvm forms a loop (the predicate of `on_domain_load_netvm_loop_check()`, shared through one helper). The set handler writes only inside main's existing `if oldvalue is not None and oldvalue.is_running():`. That is a new design and needs new plan rounds.

Until then, don't release c99659fd's done record: its write can raise `libvirtError` as shown above.

## Related finding for the #1044 lane (tracker note 3)

In the same set handler, main's `oldvalue.is_running()` and `reload_connected_ips()` have no catch. An unreachable QubesDB (`qubesdb.Error`) or such a libvirt error still stops a default_netvm change for the later qubes. #1044's catch of `QubesException` and `libvirtError` doesn't cover `qubesdb.Error`.

## Models

Analysis, code, tests, commit messages, PLAN.md, RESPONSES.md, the scratch check and this file: Claude Opus 5.5 (this session, `PI_MODEL=claude-opus-5-5`, Fable unavailable per the writer gate). Plan rounds 1-3: GPT 6.3 Astra. No patch or shape round yet.
