tag: [sec:low]
covers: slchris/qubes-salt-config (the planned new issue of queue item EXP-U52-ver-qubes-salt-config-grpcproxy-bypass, not posted yet), and any later PR on slchris/qubes-salt-config that removes the GrpcProxy allow rules on grpc-policy.sls lines 160-162
Attacker: a compromised local qube that the operator listed in remotevm.grpc.csr.allowed_callers; it controls the qrexec target and the service argument it sends.
Boundary: the dom0 qrexec policy between local qubes and RemoteVMs. A call that names the relay with qubesair.GrpcProxy+<remotevm>+<service> skips the ask prompt for Exec and FileCopy, the per-target rules, and the desktop grants.
Shown: live on Qubes OS 4.3.2 (qrexec 4.3.15, v0.2.3 relay-call and agent): Exec of /usr/bin/id as root, a FileCopy pull, Exec on a RemoteVM with no rule, and a reached desktop socket. Without lines 160-162 all of these were refused and normal calls were unchanged. This is real, so the kind is sec.
Limits of the proof: the policy was hand-written from this repo's rules (the rendered policy was only parsed offline), the agent ran inside the relay qube, and a stub stood in for Xpra.
Precondition: not the default. Defaults list only qubesair-console as a caller, with Exec and FileCopy off. It needs a second caller plus Exec or FileCopy enabled on the agent or a running desktop; the desktop guide's example adds such a caller.
How common: rare. Qubes Air is an experimental community project; slchris/qubes-salt-config has 0 stars and 0 forks, and qubes-air has 2 stars.
The gain is limited too: the caller may already ask for Exec and FileCopy. What it loses is the dom0 confirmation and the per-target scoping, while Exec stays inside the agent's allow list and UnlockData and RekeyData stay refused.
Why not mid: the setup is opt-in, almost nobody uses it, and the caller already holds most of the access, so the real-world impact is low even though the boundary break is real.
Why not lower: low is the floor. It stays sec and not bug, because rarity and opt-in status lower only the priority. This also matches the sibling qubes-air SSHProxy item, a separate finding already tagged [sec:low].
Action for the judge: change the title suffix and kind_priority of item EXP-U52-ver-qubes-salt-config-grpcproxy-bypass from sec:mid to sec:low; the body carries no tag.
