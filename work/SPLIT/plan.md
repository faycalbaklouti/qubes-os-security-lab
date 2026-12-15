# SPLIT plan for QubesOS/qubes-issues#11331 (12 Dec 2026)

HW42 (2026-12-03): "Please open separate issues for separate problems." He named no parts and said nothing is not a bug; he did not ask to close.
#11331 holds two problems in qrexec-daemon.c:
 A. unmatched MSG_SERVICE_CONNECT logs policy_pending[max+1].ident instead of buf (wrong log line; OOB read at policy_pending[256] when all slots used)
 B. reap_children() skips WIFSIGNALED children: caller never answered, slot leaked

Split: open ONE new issue for B; narrow #11331 to A and retitle (one remaining problem). Fewer items for maintainers than two new + an index issue.

Evidence (honest, newer than the #11331 body): PR #256 proof (tracker 8d7f707, bare-metal 4.3.2, KSM off) shows B live (stock caller waits 60 s; PR refused in 4 s) and A's wrong log line live (SOCKET196). The read past the array itself was NOT reached live (gntalloc limit ~30 pending asks); only UBSan harness + PR unit tests. Each issue says exactly this.

Priority (skeptical): both bug:low -> Minor bug report template.
 A: socket is dom0-only; normally a wrong log string; OOB unreachable on default dom0. No security impact.
 B: needs a dom0 process to be killed (OOM killer/admin); qubes can't trigger it. Reliability only.
Label note: #11331 carries P: default from its original template; title suffix now says low; we can't relabel.

Dropped from #11331 body: the old live-dom0 regression trace (tested an earlier PR version; superseded by the PR #256 bare-metal proof, linked) and the full harness dump (linked as the full log; the decisive verbatim lines stay visible). No maintainer quoted any body text.
Judge re-read: each draft stands alone, point in first two lines, one copy-pasteable reproducer, untested scope stated.
