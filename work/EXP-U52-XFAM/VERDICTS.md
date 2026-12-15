XFAM: 2 confirmed, 5 downgraded, 2 refuted, 2 duplicate

Cross-family review of the EXP-U52 findings and the EXP-U52-ver verdicts, done on Anthropic Claude Opus 5.5 on 14 Dec 2026. Both earlier lanes did their analysis on Google Gemini 4 Neon (evidence/model-mix.txt). Code was read at the cited commits, which are still the upstream heads: slchris/qubes-air `0fc61e9` (v0.2.3), slchris/qubes-salt-config `08470ce`, and QubesOS/qubes-core-qrexec `v4.3.15`, the qrexec on the test host. The files in `evidence/` are checks I ran myself.

| Finding | Verdict | Kind:priority | Reason | Evidence |
|---|---|---|---|---|
| 01a. qubes-salt-config `salt/mgmt/remotevm/grpc-policy.sls:160-162` lets every allowed caller call `qubesair.GrpcProxy` on the relay directly | confirmed | sec:mid | dom0 checks policy once for a RemoteVM call, then runs the rewritten transport call on the relay with no second lookup, so these allow lines only ever match direct calls. A direct call names any RemoteVM and any service, and the agent leaves the per-caller check to local dom0. A compromised caller therefore skips the `ask` prompt, `service_grants` and `desktop_grants`. The effect needs Exec, FileCopy or the remote desktop enabled on an agent. The shipped defaults keep them off and the project has very few users, which keeps this at mid rather than high. | `qrexec-daemon.c:1203,1215,1271` and `parser.py:836-852` at v4.3.15 (evidence/qrexec-v4.3.15-excerpt.txt); agent `server.go:741,847-863`; EXP-U52-ver/logs/air-real-v023-3arm-bm.log probes B1-B4 (shipped v0.2.3 relay-call and agent, bare-metal Qubes OS 4.3.2); perf3bm's own qrexec journal for that run (evidence/perf3bm-qrexec-journal-and-repos.txt); 141/141 tests with lines 160-162 removed (evidence/salt-config-tests-and-hashes.txt) |
| 01b. qubes-air `dom0-scripts/policy.d/30-qubes-air.policy:68` lets every `remote-work` qube call `qubesair.SSHProxy` on the relay directly | confirmed | sec:low | Same cause, on the SSH transport. dom0 passed direct calls for `qubesair.Exec` on a tagged RemoteVM and `qubes.VMRootShell` on an untagged one to the relay's SSH transport with no prompt. It refused both once line 68 was gone. The file itself names local dom0 as the only trusted decision point (line 22). It is low because the transport handed the calls to a mock `ssh`, so no effect on a remote host was shown. SSH is also the older transport, and the remote Qubes host behind it applies its own policy. | EXP-U52-ver log probes B6, B7 and L4; perf3bm journal: `qubesair.SSHProxy+remote-...` allowed in the stock runs and "denied by policy" in the patched run |
| 01c. EXP-U52's claim that the bypass runs `qubesair.UnlockData` and `qubesair.RekeyData` on the remote | refuted | n/a | Both calls pass dom0 and reach the shipped agent, which refuses them: `authorizePrivilegedServiceCaller()` accepts only the `console-unlock` identity. EXP-U52 had used a mock `relay-call`. The verifier already refuted this, and its queued texts don't repeat it. | `server.go:800`; EXP-U52-ver log B5a and B5b: `remote: DENIED: qubesair.UnlockData is restricted to the console-unlock console identity`, exit 1 |
| 01d. `relay/transport/qubesair.SSHProxy` checks no characters in target or service and passes no `--` or `-T` to ssh | downgraded | bug:low | Hardening only. The caller controls a QubesDB lookup key and the service string, both limited by qrexec's own argument characters. The ssh host name comes from QubesDB, which dom0 writes. No effect was shown. The maintainer already lists this script as untested, with "delete or harden" still open (`docs/security-controls.md:641`). Tracker only. | `relay/transport/qubesair.SSHProxy` at 0fc61e9 |
| 01e. `qubesair.ConnectTCP` lets every caller open GUI tunnels to any RemoteVM (`grpc-policy.sls:153-156`) | refuted | n/a | This is the intended design. The policy comment says raw GUI tunnels open on the relay for every caller (`grpc-policy.sls:150-152`), and the agent dials only loopback ports 5900-5910 and 10000-10010 (`server.go:894`). Nothing beyond the rule's existence was shown. | grpc-policy.sls and server.go at the cited commits |
| 02. RF Swift on Qubes OS: template install from a script on the `main` branch, unsigned RPM and images, `/dev/uinput`, `/dev/input`, `spc_t` and host network in the default container | downgraded | bug:low | Every effect stays inside the RF qube, and on Qubes the qube is the boundary. RF Swift's own Qubes setup code says so (quoted in finding-02/report.md). The template download is TLS from the project the user chose to install, and the RPM is checked against the same release's checksums. RF Swift's security page presents device access as a trade-off, and `rfswift audit` rates `/dev/uinput` low. No container escape was shown. Agrees with both lanes. | finding-02/poc/rfswift-part2.log (the podman inspect lines are there); rfswift.io/docs/security |
| 03. qubes-terraform-poc: README policies, undocumented reach of `qubes_policy` and `qubes_prefs`, `--nogpgcheck`, newlines in `render_rule` | downgraded | bug:low | The README policies fail closed (`PolicySyntaxError`, `Request refused`). `qubes_policy` and `qubes_prefs` need Admin API rights that an administrator grants on purpose, so their reach is by design and only undocumented. `--nogpgcheck` applies to an RPM file the administrator names, and the management qube could import the same content through the Admin API anyway. The `render_rule` injection needs attacker-written HCL. No attacker crosses a boundary. Agrees with both lanes. | finding-03/poc/tf-live-bm.log:8,10; tf-live-bm3.log:19 |
| 03b. A management qube that may create and tag qubes can tag one `backup-restore-mgmt` | duplicate | n/a | Duplicate of EXP-U23-04, our confirmed sec:mid finding in `qubes/ext/admin.py`, queued as EXP-U23-ver-04-backup-restore-tags. The provider only exposes the same stock flaw. | finding-03/poc/tf-live-bm3.log:20; EXP-U23-ver/SUMMARY.md |
| 04. qubes-task and `3isec-dom0.repo`: no `includepkgs`, unsigned repodata, `NameError` crashes, `--allowerasing` | downgraded | bug:low | Adding the repo gives unman's signing key dom0 root by design, because every task RPM runs Salt as root in `%post`. So `includepkgs` would not contain a stolen key. Qubes' own dom0 and Fedora repos also run without `repo_gpgcheck` (checked on perf3bm), and no rollback to a vulnerable version was shown. The `NameError`s are crashes. Agrees with both lanes. | finding-04/poc/qubes-task-live.log:75; evidence/perf3bm-qrexec-journal-and-repos.txt (repo files) |
| 04b. The live r4.3 3isec repo still ships the unfixed `3isec-qubes-git` and `3isec-qubes-mullvad-vpn` RPMs | duplicate | n/a | Duplicate of our open unman/shaker#36 [sec:mid] (`qubes.Git` ignores the qrexec argument) and of tracker Advisory 56 (the mullvad `update_dns.nft` file). Nothing new to file. | https://github.com/unman/shaker/issues/36; tracker advisories/02-outside-threat-model-worth-fixing/56-MEDIUM-community-shared-folders-shaker-qusal-ansible-qubes-pass-and-split-tools.md |
| 05. Kali recipes (Forum #19071 and #43654): obsolete key, key in `trusted.gpg.d`, `full-upgrade` removing Qubes packages, sshd plus `nft flush ruleset` | downgraded | bug:low | These are forum recipes, not project code. The obsolete key fails closed (`apt-get update` exit 100). The template's Qubes source carries `signed-by`, so the global Kali key doesn't apply to it. sshd listens in a qube whose net qube doesn't forward unsolicited inbound connections by default, and no connection or login was shown. The package removals are a functional bug. Agrees with both lanes. | finding-05/poc/kali-live.log:64,76,117,363-365; inv-kali-appvm.json; inv-debian-13-xfce.json |

## The two confirmed findings

### 01a. qubes-salt-config: direct `qubesair.GrpcProxy` calls

Security grounds: a compromised local qube listed in `remotevm.grpc.csr.allowed_callers` controls the target and service it passes to `qrexec-client-vm`. When it calls the relay's `qubesair.GrpcProxy` directly, it gets past the local dom0 policy. Both the project (`30-qubes-air.policy:22`) and the agent (`server.go:741,847`) treat that policy as the only per-caller check. The caller then reaches any RemoteVM and service without the `ask` prompt, outside its `service_grants` and `desktop_grants`.

Precondition: the gRPC transport is deployed with `mgmt.remotevm.grpc-policy`, and an agent has Exec or FileCopy allowed or runs the remote desktop. The defaults list only `qubesair-console` as a caller and allow only Ping, UnlockData and RekeyData on agents (`config.jinja:659,705,718-719`). Running commands and desktops on remote qubes is what the tool is for, but few people use it: qubes-salt-config has 0 stars and qubes-air has 2.

Shown: a bare-metal Qubes OS 4.3.2 run with the shipped v0.2.3 `relay-call` and agent. Before the fix, direct calls did four things that policy said needed a prompt or were denied:

- ran `/usr/bin/id` through Exec on a RemoteVM whose policy says `ask`;
- pulled a file through FileCopy;
- ran Exec on a RemoteVM outside the zone tag;
- opened the agent's fixed desktop socket with `desktop_grants: []`.

With the direct allow lines removed, every one got `Request refused` (exit 126), and the legitimate Ping still reached the agent.

Not covered by that run: Exec and FileCopy were enabled beyond the defaults (`QUBESAIR_EXEC_ALLOW=/usr/bin/id`, agent `--allow` with Exec and FileCopy). The agents ran on loopback inside the relay qube. The desktop socket was a UID-1000 test listener, not Xpra. The policy was a hand-written equivalent of the rendered state, and StartApp was not probed.

### 01b. qubes-air: direct `qubesair.SSHProxy` calls

Security grounds: a compromised local qube tagged `remote-work` controls the target and service it passes to `qrexec-client-vm`. When it calls the relay's `qubesair.SSHProxy` directly, the relay sends any service to any RemoteVM over SSH. That skips the `ask` rules for Exec and Deploy and the deny for everything else in `30-qubes-air.policy`.

Precondition: `dom0-scripts/init-qubes-air.sh` installed the policy, and the RemoteVMs use the SSH transport (the default in `create-remotevm.sh`).

Shown: dom0 passed direct calls for Exec on a tagged RemoteVM and `qubes.VMRootShell` on an untagged one to the relay's SSH transport (exit 0, no prompt), and refused both after line 68 was removed. The transport handed the calls to a mock `ssh`, so nothing ran on a remote host.

## Where they go, and fix status

Neither repository has a SECURITY.md, and GitHub reports private vulnerability reporting as off for both (`enabled: false`). So the public issue tracker is the project's channel. Nobody has reported this yet:

- qubes-salt-config has 92 PRs and no issues, and none of the PRs covers this.
- Searches on qubes-air for SSHProxy, GrpcProxy, Section B, grpc-policy and policy bypass find nothing related.
- `docs/submissions.md` has no entry for either repository.

The maintainer's PRs #8 and #9 in qubes-salt-config meant `desktop_grants` to allow "exact caller/RemoteVM pairs", and this bypass defeats that.

Both items come from one wrong assumption: that dom0 checks the rewritten transport call a second time. It is written as note `[C1]` in both policy files and in qubes-air `docs/grpc-transport-design.md:159`. In fact dom0 checks once (`qrexec-daemon.c:1203`) and then runs the call on the relay (line 1271); perf3bm's journal shows a single decision per legitimate call. One person maintains both repositories. The quieter option is therefore one issue on slchris/qubes-air that names both files, tagged [sec:mid]. Two cross-linked issues, as the verifier queued them, also work.

The fix has been tested as a policy change, but no patch is ready to send. The verifier's patched run removed the direct allow lines and kept the deny, and the host's journal confirms the result. For qubes-salt-config, the smallest change deletes lines 160-162. Line 164 (`@adminvm`) can stay because dom0 is trusted, and the test suite passes 141/141 either way (re-run here). For qubes-air, the change deletes line 68 and the comments that justify it (lines 31-33, 62-65 and the `[C1]` note).

The patches prepared in EXP-U52 can't be sent. Gemini wrote them, they carry the `Co-authored-by: sisyphus-dev-ai` trailer and they put attack narratives in comments. The qubes-air one also rewrites the SSHProxy script beyond the bug. A PR needs a Fable 5.2 rewrite through the council. It should add a test that the rendered policy has no per-caller `qubesair.GrpcProxy` allow, since no test covers these lines today.

## The verifier's downgrades

EXP-U52-ver downgraded nothing from security to bug. It refuted one part of 01 (UnlockData and RekeyData), and the real agent's identity check settles that. It kept 02-05 at bug:low. I checked each against the Qubes threat model and against the target project's own model, and the facts in all four reports match their logs. Each keeps its bug label for a stated reason:

- the effect stays inside one qube;
- the user chose to trust the signing key or the project;
- the defect fails closed;
- or the input has to come from the administrator.

## Corrections the judge needs before posting

These apply to JUDGE-QUEUE/items/EXP-U52-ver-qubes-salt-config-grpcproxy-bypass.json and EXP-U52-ver-qubes-air-sshproxy-bypass.json and the texts they point to.

1. The qubes-air grounds say the caller "invoked qubesair.Exec on a tagged RemoteVM and qubes.VMRootShell on an untagged RemoteVM". It only reached the relay's SSH transport, which passed the calls to a mock ssh. The precondition needs "and the RemoteVM uses the SSH transport", and the tag should be [sec:low].
2. The salt-config text says the run "opened the remote Xpra socket". A test listener stood in for Xpra. The precondition about Exec, FileCopy or the desktop being enabled has to stay in the grounds. The line range is 160-164, since 165 is the deny that stays.
3. "zone tags" adds little: `qubesair.RegisterRemoteVM` tags every RemoteVM `remote-zone`, so the per-target grants are what this bypasses.
4. Drop the ConnectTCP sentence (row 01e).
5. The proof README in EXP-U52-ver lists `qubes.StartApp` and `qubesair.Deploy` among the bypassed services. It also says the agent refuses `BeginBootstrap` and `CompleteBootstrap`. None of these were probed, so mark them as untested or as read from code. Its tested paragraph repeats the Xpra wording from point 2.
6. Publish the EXP-U52-ver proof folder, not the EXP-U52 one, which still claims the UnlockData execution and ships the unusable patches.
7. Folds must use role names, not the per-run qube names (`e2e-u52v-*`).

## What I checked myself

No new lab run was needed, because the code and the host's own logs settle each verdict.

- I read the qrexec daemon and policy code at v4.3.15 at the lines cited above.
- For both projects I read the policies, transport scripts, agent authorization code and Salt defaults at the cited commits.
- I re-read perf3bm's dom0 journal for the verifier's run (same boot_id `3b9fd373-11cb-4d5b-96c0-b7f82e6a8b4d`, KSM off). It logs one policy decision per legitimate RemoteVM call, and the direct transport calls as allowed before the fix and denied after, matching the lane's log.
- The staged transport scripts are byte-identical to the shipped ones, and the `relay-call` hash matches the pin in `config.jinja`. The agent reported version 0.2.3, but I did not tie its binary hash to the pinned .deb.
- I re-ran the qubes-salt-config test suite on the stock tree and on the 3-line fix: 141/141 OK both times.
- I checked the stock repo files on perf3bm, read-only.
- I searched GitHub (anonymous API), our submissions list and the judge queue for duplicates.
