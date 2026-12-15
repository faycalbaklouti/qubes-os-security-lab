# Lane Q: mirage/qubes-mirage-firewall #241 and #242

No maintainer had commented on #238-#242 or reviewed either PR (checked before each push and before the final
edit), so both were rewritten in place. No comments were posted and no new PR was opened. CI (reproducible
build + hash check) is green on both new heads.

Order of events: the reduced #242 and the reworded #241 were force-pushed (08:2x UTC) before the end-to-end
rule reached this lane. Both PRs were then converted to draft, tested end to end on the bare-metal Qubes host
(perf2bm), and marked ready for review again only after the tests passed and the bodies carried the results.
The tested kernels are exactly the pushed trees (#242 `2b063149...` built from e76dc9a; #241 `74e92df2...`
built from 143f3e05, same tree as 15dbfed).

## #242: reduced from +558/-185 in 8 files to +24/-9 in 2 files

New head `e76dc9a2` (was `84ea88fa`), branch `faycalbaklouti:fix/dns-proto-and-openbsd-flip-238-239`.
New title: "rules: enforce specialtarget=dns with proto=, and do not skip unresolved drop rules".

| Commit | Change |
|---|---|
| `a3919c2` | `specialtarget=dns` + `proto=tcp/udp` now limited to the DNS servers and port 53; `proto=icmp` with `specialtarget=dns` never matches. Fixes #238. Smaller than C1's split-1 (no restructure). |
| `262719a` | Unresolved `dsthost=` drop rule now matches (packet dropped); unresolved accept rule still skipped. Part of #239. |
| `e76dc9a` | `update hashsum` -> `2b0631490d0c2d01e250e92a048f910862ee49682089c73d3c0a4ac2430e663d` |

Dropped entirely: the client-to-client drop in `Rules.from_client` (reversal of upstream `87df5bd`), the NAT
owner table, `Dao.read_rules` rewrite, vif add/remove changes, DNS request matching in `my_dns.ml`, the
`--ipv4-gw` DNS path in `dispatcher.ml`, the `free_udp_port` tuple change and the Salt script. The PR body
says the rest of #239 (OpenBSD-flip DNS path, `free_udp_port`) is not included and that client-to-client
traffic is unchanged on purpose. The bare-metal OpenBSD claim (binary `53d154ce...`, not the PR head) is gone.

Tests (evidence tiers):
- `ocamlformat 0.27.0 --check *.ml *.mli`: clean (`logs/ocamlformat-q242.log`).
- Reproducible build, project Dockerfile image `localhost/verify-fable-e3-mirage-builder`, twice from clean
  trees: both `2b0631490d0c...` (`logs/build-q242.log`, `logs/build-q242-final.log`).
- Harness (real `rules.ml` + `packet.ml`, stub `fw_utils.ml` types, dune default context against the build's
  duniverse; calls `Rules.find_first_match`): 22 cases, 8 fail on main `1c582c8`, 1 after commit 1, 0 at head
  (`logs/harness-rules.log`; code in `out/harness/`; output and code also folded into the PR body).
- END TO END (live, bare metal, Qubes OS 4.3.2, Xen 4.19.6-7, qubes-core-dom0 4.3.53): throwaway
  `e2e-q-client` -> `e2e-q-fw` (Mirage PVH) -> `e2e-q-net` (no uplink, local DNS/echo/HTTP), capture in the
  netvm, stock `a2be6be5` vs patched `2b063149`. #238 case: stock forwarded 3/3 non-DNS UDP probes, patched 0/3;
  DNS over UDP answered on both; DNS over TCP dropped on both. #239 drop-rule case with DNS silent: stock
  forwarded SYNs to the blocked host and all other traffic, patched forwarded nothing but its own DNS queries;
  with DNS up both behave the same. Regression (default rules: DNS UDP/TCP, HTTP, UDP echo, TCP connect) and
  live `qvm-firewall` reload identical on both. Proof: `proof/242/README.md`, raw logs + pcaps `proof/raw/out/`.
- Not tested: OpenBSD NetVM, real uplink, long-running/load. Package freshness of perf2bm not checked.

## #241: description and commit message corrected, code unchanged

New head `15dbfed1` (was `143f3e05`); same tree, only the commit message reworded (removed "not yet built").
Body now says the build gives `74e92df2...` = committed hash, and reports the end-to-end test: same bare-metal
setup, NAT source ports of the first five flows over two boots. Stock: 25781 14816 54262 37580 30132 on both
boots (and 25781 first on all 12 boots without this change). #241: 7868 8273 52855 12459 45109 then
61640 3184 21838 14094 63183. Normal traffic and rule reload work. Proof: `proof/241/README.md`.

## Hash-file conflict

The CI job fails unless `qubes-firewall.sha256` matches the build, and contributors update it in their PRs
(#227, #231, #235). Both PRs now say that whichever merges second needs the hash regenerated and that we will
rebase and rebuild it. The PRs no longer touch the same source file (only the hash file).

## Outputs (AWS `/srv/qubes-lab/runs/completion-20261212/Q-mirage/`)
- `out/patches-242/`, `out/patches-241/`: the pushed commits as patches
- `out/body-242.md`, `out/body-241.md`: PR bodies as posted
- `out/harness/`, `logs/`: harness code and all logs; `build.sh`: the build wrapper
- `proof/242/README.md`, `proof/241/README.md`, `proof/raw/` (scripts, versions.txt, per-pass run.txt, pcaps, console logs): end-to-end proof for publication
- `summary.json`
