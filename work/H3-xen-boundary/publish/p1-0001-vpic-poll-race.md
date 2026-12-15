# Xen vPIC: poll-flag clear races with other vCPUs and can reach a BUG_ON

Status: open in Xen 4.17 to 4.22 and staging. RFC patch prepared, not sent.

## What breaks

An x86 HVM guest with two or more vCPUs can, by reading and writing the
emulated interrupt controller ports (0x20, 0xa0) from two vCPUs at once, make
Xen reach `BUG_ON(irq < 0)` in `vpic_intack()`. That check is compiled into
release builds, so hitting it stops the host.

`vpic_ioport_read()` clears the `poll` bit without the vPIC lock. The bit shares
a byte with `special_mask_mode`. A locked write from another vCPU that lands
between the load and the store of that byte is lost, and `int_output` no longer
matches the state `vpic_intack()` computes.

## Who can trigger it

Any HVM guest kernel with at least two vCPUs. No passthrough and no device
model cooperation is needed. PVH guests have no vPIC.

## Evidence tier: harness plus disassembly. Not shown on a booted Xen.

- `harness/vpic/` compiles the unmodified text of `xen/arch/x86/hvm/vpic.c`
  and replays the interleaving in one thread. The load and the stale store of
  the byte are done by hand; everything else is the real code. Result:
  `BUG_ON(irq < 0) hit`. With the patch, both serial orders pass. Log:
  `logs/vpic-harness.log`.
- Release build of staging: the byte is loaded at `vpic_intercept_pic_io+0x63`
  and stored at `+0x2b6` with no lock in between (`logs/vpic-nd-objdump.txt`).
- The race itself was not hit. The window is a few instructions on the reading
  vCPU unless its pCPU takes an interrupt there. How hard it is to hit from a
  guest was not measured.

## How to verify

    sh harness/vpic/run.sh <xen tree> harness/vpic/fix.diff

Expected: "unpatched, replayed interleaving" ends with `RESULT: BUG_ON reached`,
all other runs end with `RESULT: no BUG_ON`.

## Fix

`kits/01-vpic-poll-lock/`: take the vPIC lock around the test-and-clear.
An earlier version has been in this repository since 5 December 2026
(`patches/verified/post-saturation/p1-xen-419/0001-*.patch`).

Under Xen's rules this is a security issue (guest-reachable BUG in a release
build). Because it is already public here, the kit goes to xen-devel with
security@xenproject.org in Cc.
