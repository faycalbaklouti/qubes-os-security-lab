# tor-control-panel#6: the torrc parser accepted hostile plugin lines, and the writer saved refused configs (sandbox runs)

In sandbox runs of the real tcp-write-torrc, the upstream version accepted four hostile plugin lines in its parser. Its writer saved three configs that should have been refused, and exited 0. It also printed a false Unicode error for legitimate configs. Two patched versions, `sub-f2` and `v2`, refused every hostile input in the suite and still accepted the ten legitimate GUI configs.

The results are in [`tor-control-panel.log`](tor-control-panel.log). A later live run on a Whonix-Gateway 18 qube, of 16 December 2026, is in the [v3 record](../Kicksecure__tor-control-panel__issue-6-v3/README.md).

Issue: [Kicksecure/tor-control-panel#6](https://github.com/Kicksecure/tor-control-panel/issues/6), closed as not planned on 16 December 2026. The audit's account closed it because [org-ai-assisted/tor-control-panel#18](https://github.com/org-ai-assisted/tor-control-panel/pull/18) fixes all three problems. The audit's pull request [Kicksecure/tor-control-panel#7](https://github.com/Kicksecure/tor-control-panel/pull/7) was closed for the same reason.

## Result

Both patches gave the same results:

| Check | upstream | `sub-f2` and `v2` |
|---|---|---|
| 10 legitimate GUI configs | accepted | accepted |
| 4 hostile plugin lines | accepted | rejected |
| `User root` and a lowercase keyword | rejected | rejected |
| Writer: legitimate obfs4 and snowflake configs | written, with a false Unicode error | written |
| Writer: three configs it should refuse | written, `rc=0` | refused, `rc=1` |
| Result of the suite | 7 failures, exit 1 | 0 failures |

The hostile plugin lines are `ClientTransportPlugin` lines. The three configs for the writer are `User root`, a plugin line with `exec /bin/sh`, and bidi-control Unicode.

The failures of the upstream run, from [`tor-control-panel.log`](tor-control-panel.log):

```text
FAIL hostile 'CTP obfs4 exec /bin/sh with UseBridges 1' rejected (ACCEPTED)
FAIL hostile 'CTP obfs4 exec obfs4proxy with extra args' rejected (ACCEPTED)
FAIL hostile 'CTP obfs4 socks5 (external proxy form)' rejected (ACCEPTED)
FAIL hostile 'CTP unknown type with UseBridges 0' rejected (ACCEPTED)
[...]
FAIL tcp-write-torrc refuses 'User root' torrc (rc=0, written=True)
[...]
FAIL tcp-write-torrc refuses CTP exec /bin/sh (rc=0, written=True)
[...]
FAIL tcp-write-torrc refuses bidi-control Unicode (rc=0, written=True)
RESULT: 7 failure(s)
EXIT 1
```

`sub-f2` rejects the hostile plugin lines with `Invalid ClientTransportPlugin configuration`. `v2` rejects them with `Unexpected ClientTransportPlugin line`.

The second file, [`control_port_baseline.log`](control_port_baseline.log), comes from a Tor started with its own control socket. It shows that a `SETCONF` sent to that socket made Tor start a plugin program:

```text
RESULT: SETCONF made tor exec the plugin: uid=1000(ubuntu) gid=1000(ubuntu) groups=1000(ubuntu),4(adm),24(cdrom),27(sudo),30(dip),105(lxd),993(kvm)
```

## Not covered

- A Whonix-Gateway qube. The live test is in the [v3 record](../Kicksecure__tor-control-panel__issue-6-v3/README.md) and in the [record of the pull request](../Kicksecure__tor-control-panel__7/README.md).

## Files

The files are unchanged copies from the test run, with no lab host names, addresses or instance IDs in them.

| File | Bytes |
|---|---|
| [`tor-control-panel.log`](tor-control-panel.log) | 7298 |
| [`control_port_baseline.log`](control_port_baseline.log) | 1528 |

Models used: test runs by a model that no record names, publication of the logs by Claude Opus 5.5, page text by Claude Opus 5.5, text review by GPT 6.3 Astra.

Written with AI assistance.
