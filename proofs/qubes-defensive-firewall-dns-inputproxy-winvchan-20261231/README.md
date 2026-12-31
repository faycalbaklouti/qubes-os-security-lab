# Firewall, input proxy and Windows vchan fixes

Five small fixes for bugs where one Qubes OS component hands another component something it cannot handle. Each fix is its own pull request series, and tests are in their own commits where the repository has a place for them. The harnesses run the real code of the patched files. They fail on the base commits and pass with the patches.

## What the patches change

| Repository | What breaks | Fix |
|---|---|---|
| `qubes-core-admin` | `qubesd` accepts a firewall network such as `1.2.3.4/08` and keeps the leading zero. `nft` rejects it, so the net qube cannot load its firewall and blocks all traffic of the qubes behind it. | Store the parsed prefix length instead of the text that was typed. |
| `qubes-core-admin` | `qubesd` accepts `proto=icmp specialtarget=dns`. The net qube turns it into `icmp dport 53`, which `nft` rejects, with the same blackout. | Refuse the combination when the rule is created, like `dstports` and `icmptype` are already checked. |
| `qubes-core-agent-linux` | A `specialtarget=dns` rule with a port range around 53, such as `1-1024`, is skipped when the `nft` rules are built. A drop rule has no effect, although `is_blocked()` treats the traffic as blocked. | Match the DNS servers on port 53 when the range includes it. |
| `qubes-app-linux-input-proxy` | `input-proxy-receiver` stores the `--name` argument as a pointer into `argv` and calls `free()` on it at exit. | Copy the argument with `strdup()`. |
| `qubes-vmm-xen-windows-pvdrivers` | When the notification of the peer fails, `libxenvchan_write()` adds `-1` to the buffer position. The next pass sends the byte in front of the buffer and the call reports success. | Return `-1` as soon as `do_send()` fails. |

The three firewall fixes are independent. The two `qubes-core-admin` commits and their tests split into two pull requests.

## Checks

| Harness | Code it runs | Before | After |
|---|---|---|---|
| `h01_firewall_rule_to_nft.py` | `qubes.firewall.Rule` from `qubes-core-admin`, then `prepare_rules()` from `qubes-core-agent-linux`, then `nft -c` | two rules fail in `nft`, and the DNS drop rule is missing | `qubesd` refuses the first rule, and `nft` accepts the other two with the drop rule in place |
| `h02_input_proxy_name.py` | the real `input-proxy-receiver.c`, built with ASan, run with `--name` | ASan reports a `free()` of memory that `malloc()` never returned | no report |
| `win_libxenvchan_write.c` | the real `libxenvchan/io.c`, built on Linux with stand-ins for the Windows headers, with a failing event channel notification | the call returns 16 and reports success | the call returns -1 |

The unit tests are in the firewall test modules of `qubes-core-admin` and `qubes-core-agent-linux`.

## Limits of the evidence

I ran unit tests and the harnesses on a Linux build host. I did not test on a live Qubes OS system and I did not run Windows code. The Windows harness compiles the real `io.c` on Linux. It uses small stand-ins for the Windows types and the Xen control library, so it shows the control flow of `libxenvchan_write()` but not a run inside a Windows qube. The input proxy is tested only on a Qubes test machine, so its fix has a harness and no test commit.

A firewall rule saved earlier with that protocol and target is now refused when `qubesd` loads the firewall of the qube. Such a rule already made the net qube drop all traffic.

## Earlier work and overlap

I left out findings that existing pull requests or issues already cover, and findings that need a decision from the maintainers or a test setup I do not have.

| Topic | Existing work | Why it is not patched here |
|---|---|---|
| Port ranges and conntrack in the net qube firewall | `QubesOS/qubes-core-agent-linux#704` | It changes `is_blocked()` and the conntrack drop. The skipped DNS rule in `prepare_rules()` is a different place. |
| DNS rules with a protocol in the Mirage firewall | `mirage/qubes-mirage-firewall#238` and `#242` | Another firewall implementation. The Python firewall is patched here. |
| Empty firewall payloads | `QubesOS/qubes-core-admin#1019` | Different input, no shared code. |
| Dom0 update keys | `QubesOS/qubes-core-admin-linux#254` | Cached packages of an earlier `--enablerepo` run can still fail the key check of a later run. A fix touches the same flow, and I can test it only on a live dom0 with an UpdateVM. |
| Input proxy keyboard codes | `QubesOS/qubes-app-linux-input-proxy#45` | It limits key codes. The unfiltered reverse channel of `input-proxy-sender` needs a design decision about `input-dom0-proxy`. |
| Linux `libxenvchan` | `QubesOS/qubes-vmm-xen#224` | A crash when the server setup fails in the Linux library, not the Windows one. |
| Windows pvdrivers | `QubesOS/qubes-vmm-xen-windows-pvdrivers#9` and `QubesOS/qubes-issues#11361` | Grant revocation in `xenbus` and `xenvbd`. This patch touches `libxenvchan` only. |
| U2F policy rules of removed qubes | `QubesOS/qubes-desktop-linux-manager#374` | Open work on the same policy file. The other findings in this area need a design decision. |

Findings without a patch:

- Split GPG 2 rejects an inquiry that `libassuan` splits over two `D` lines, which breaks decryption with 4096-bit ElGamal keys. The server also keeps reading buffered commands after it closed the connection. A fix has to reassemble the data in security-sensitive parsing code, so I left it for the maintainers.
- The Split GPG client wrapper drops the dry-run and status options when importing keys. Version 1 of Split GPG gets little new work because of Split GPG 2.
- `input-proxy-arg` cuts a USB serial number at a slash. `qrexec-daemon` already replaces spaces and other characters in the service name, and a new format would change which policy lines match.
- Some edge cases of destination hosts, such as an empty host name or a prefix of `0` given as an argument, do not come in through the Admin API.
- The Windows qrexec agent can wait on more handles than Windows allows. The MSVC build of the Windows vchan library has no CPU fence for the notify flags. The Windows QubesDB daemon and the vchan client setup have retry and flush gaps. All of these need a Windows build and a test in a Windows qube.

## Files

- `patches/<repository>/` has the commits as `git format-patch` output, fixes and tests in separate commits.
- `harnesses/` has the harnesses above and the small header stand-ins in `win-stubs/`.
- `trees.json` has the base commit, the final commit and tree, and every commit of each repository.
- `verify.sh` applies the patches with `git am` and runs every check. `verification.log` is its output.
- `style-check.log` lists the checks of every commit message and of every patch series.

Run it with `REPOS_SEARCH_PATH=/path/to/checkouts ./verify.sh`. It needs a C compiler with ASan, the nft tool, and Python with the test dependencies of `qubes-core-admin`.

<details><summary>Models used</summary>

| Step | Model |
|---|---|
| Discovery of the findings | Gemini 4 Carbon |
| Patches, tests, harnesses and this page | Claude Sonnet 5.5 |
| Cross-family review | Gemini 4 Neon |

</details>

Written with AI assistance: Gemini 4 Carbon found the bugs, Claude Sonnet 5.5 wrote patches, tests and page, Gemini 4 Neon reviewed.
