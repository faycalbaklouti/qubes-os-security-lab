# VPN DNS servers, qmemman requests and meminfo-writer wake-up

Four small fixes in three repositories. A net qube behind a VPN sends the DNS queries of its downstream qubes to the servers of the VPN. A qube with a high process ID still gets its `meminfo-writer` started. `qmemman` answers a memory request for a domain it has just learned about, and a stuck balance no longer gives a domain a negative memory target. Fixes and tests are in separate commits where the repository has tests for the code. The harnesses run the real code of the patched files. They fail on the base commits and pass with the patches.

## What the patches change

| Repository | What breaks | Fix |
|---|---|---|
| `qubes-core-agent-linux` | With systemd-resolved, `qubes-setup-dnat-to-ns` uses the global DNS servers whenever one exists. Without a global server it maps the primary DNS address of the qubes behind it to the first link in the list, which is usually the uplink. A VPN link that routes all queries (`~.`) is ignored in both cases. | The script also reads the `Domains` property. When a link has the routing domain `.`, only the servers of those links are used. A link of that kind with no IPv4 server leaves the list empty, so the existing rules drop IPv4 DNS requests. |
| `qubes-core-qrexec` | `qrexec-agent` does not signal `meminfo-writer` when its process ID is above 65535. Linux allows IDs up to 4194304. The writer then never starts and `qmemman` gets no memory statistics from that qube. | Only the check for IDs 1 and below stays. It keeps `kill()` from signalling init, the process group of the agent or every process. |
| `qubes-core-admin` | When a domain does not give back memory, `do_balance()` gives up and sets the target of the domain it was waiting for to the free memory of Xen. If other domains hold assigned but unused memory, that number is negative and so is the target. | The target is never below the balance request, or below what the domain holds when it was to receive memory. |
| `qubes-core-admin` | A client that asks for memory for a new domain sets a flag to refresh the domain list. Only the xenstore watcher read it. A request over `qmemman.sock` that comes before the watcher sees the domain, as when a preloaded disposable sets its memory, ends with a `KeyError` or a `TypeError` and the client gets no answer. | The request handler reads the flag too, and `do_balloon_dom()` reads the memory of the requested domains before it uses them. |

## Checks

| Check | Code it runs | Before | After |
|---|---|---|---|
| `dnat_vpn_dns.py` | `get_dns_resolved()` of the real script with the real `dbus` module, and a fake system bus that answers the `DNS` and `Domains` properties of systemd-resolved. Five cases | A global server or the uplink wins over a VPN link with `~.`, and a VPN link with only an IPv6 server gives the uplink server | The VPN server comes first, or the list is empty. The two cases without `~.` come out as before |
| `meminfo_writer_pid.py` | `wake_meminfo_writer()` cut out of the real `qrexec-agent.c`, built with `-Wall -Wextra -Werror` and the address and undefined behaviour sanitizers. `kill()` is replaced by a function that prints. Seven pid files | No signal for 65536 and 4194303 | A signal for both. 1, 0, a negative number and an empty file still get none |
| unit test `test_000_balance_fallback_keeps_memory_of_acceptor` | the real `do_balance()` with a free memory of minus 1300 MiB | the target of dom0 is minus 150 MiB | the target is 1200 MiB, what dom0 holds |
| unit test `test_010_request_for_new_domain_refreshes_domain_list` | the real request handler, the real watcher and the real `do_balloon_dom()` over a socket pair, with a fake Xen | `KeyError` and no answer | `OK` |

The second unit test still fails with only the handler change. The `do_balloon_dom()` change is needed too. After the fixes, all 9 tests of the qmemman module pass. The code formatter and pylint report nothing on the touched Python files. The DNS script still parses.

## Earlier work and overlap

No patch here repeats an open or merged item. These are close to them.

| Item | Relation |
|---|---|
| QubesOS/qubes-core-admin#1006 | It changes how qmemman balances surplus memory in `systemstate.py` and `qmemmand.py`. These patches touch the stuck-balance fallback, the request handler and `do_balloon_dom()`. Both add tests to `qubes/tests/qmemman.py`, so one needs a rebase after the other. |
| QubesOS/qubes-core-agent-linux#711 | It deletes DNS conntrack entries at the end of `qubes-setup-dnat-to-ns`. The fix here edits the choice of servers in `get_dns_resolved()`. |
| Earlier bundle for early boot, network setup and qmemman | It edits the D-Bus error handling at the top of the same function and adds a test to the same test file. Both series apply with `git am` on the same base commit, with the earlier bundle first. I did not try the reverse order. |

## Findings not patched

I left these out because the fix changes behaviour that only a live Qubes OS test can judge, or because it needs a design decision from the maintainers. I did not check these claims again here.

| Area | Left out |
|---|---|
| qmemman | A domain that holds memory can clear its own stuck marker by reporting a higher need. That is on purpose, so that a domain is not starved. `inhibit_balloon_up()` compares against a value that is never below its own limit, so it cannot trigger. Making it work changes every balloon request. A fallback that stops the balance also skips the update of the available memory file. |
| `qubes-setup-dnat-to-ns` | Links that only set `DefaultRoute` and have no `~.` are not preferred. The `dnat-dns` chain has no interface group. The hooks ignore `disable-dns-server`. The Debian package ships a `dhclient.d` link that points to a Python script. |
| `meminfo-writer` and `qrexec-agent` | The agent wakes the writer once. The writer blocks `SIGUSR1` only after the fork. `qmemman.sock` is created with mode 0777. |

## Limits of the evidence

I ran unit tests and the harnesses on a Linux build host. I did not test on a live Qubes OS system, with a real systemd-resolved, a real VPN link or a real balloon driver. The fake bus follows the documented layout of the property that lists domains. Each entry has the interface index, the domain name and a routing flag. I assumed that resolved lists `~.` as a single dot. A real resolved may differ.

A VPN link and an uplink that both have `~.` keep the order resolved gives them. The fix does not choose between them.

The request handler now uses the Xenstore handle of the watcher from the thread that serves the socket, while the main thread waits for watch events. The Xenstore library allows that, but I did not run it against a live `qmemmand`.

The core-admin patches change 30 non-test lines. The core-agent-linux patch changes 8 lines and the core-qrexec patch 4 lines.

## Files

- `patches/<repository>/` has the commits as `git format-patch` output. The qmemman fixes come with tests in the next commit. The other two repositories have no fixture for these code paths, so their checks are the harnesses.
- `harnesses/` has the two harnesses above.
- `trees.json` has the base commit, the final commit and tree, and every commit of each repository.
- `verify.sh` applies the patches with `git am`, compares the trees and runs every check. `verification.log` is its output.
- `style-check.log` lists the checks of every commit message and of every patch series, and of this page.

Run it with `REPOS_SEARCH_PATH=/path/one:/path/two ./verify.sh`. `VERIFY_TMP` names the directory for scratch files. It needs git, bash, tar, gcc, and Python with pytest, lxml, jinja2 and dbus. The checkouts are the three patched repositories.

<details><summary>Models used</summary>

| Step | Model |
|---|---|
| Discovery of the problems | Gemini 4 Carbon |
| Patches, tests, harnesses and this page | Claude Sonnet 5.5 |
| Cross-family review | Gemini 4 Neon |

</details>

Written with AI assistance: Gemini 4 Carbon found the problems, Claude Sonnet 5.5 wrote the patches and page, Gemini 4 Neon reviewed them.
