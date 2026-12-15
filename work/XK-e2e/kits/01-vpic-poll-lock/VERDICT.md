# Kit 01: x86/vpic poll flag (item post-saturation/p1-xen-419/0001)

Status: SEND as public RFC to xen-devel, security@xenproject.org in Cc.

Base: xen.git staging fd1959f8f6f5. Branch `h3/vpic` in the lane worktree.
Attacker: x86 HVM guest kernel with >= 2 vCPUs. Effect: BUG_ON(irq < 0) in
vpic_intack(), present in release builds (host stops).
Xen AGENTS.md 5.1: steps 1 to 3 all yes.

Evidence tier: harness on the real vpic.c text with a replayed interleaving
(pre-fix BUG_ON, post-fix pass, `../../logs/vpic-harness.log`), release
disassembly (`../../logs/vpic-nd-objdump.txt`), x86_64 builds debug and
release (`../../logs/build-*-patched.log`). The race was not hit on a booted
Xen and the lab was not used.

Files: `0001-*.patch` (note below `---`), `recipients.txt`.
