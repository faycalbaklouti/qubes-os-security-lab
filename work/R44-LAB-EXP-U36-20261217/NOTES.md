# R44-LAB-EXP-U36-20261217 notes (working file, newest last)

skills loaded: qubes-submission-council, qubes-description-quality, clear-human-communication, qubes-code-quality (sections 0-5) 2026-12-17T14:50Z
model: anthropic/claude-opus-5-5 (PI_MODEL of this session; Fable unavailable at start, family.note)

- 14:38 lab host aws: 32 vCPU, 123 GiB RAM (113 GiB available), 405 GB free, nested KVM Y, KSM run=0; no 4.3.2 lab VM
  running there (/srv/qubes-lab/vm absent). aws3 and aws4: SSH connection timed out at 14:39.
- 14:45 capacity: "CAPACITY OK host=ip-10-77-1-179 private_labs=1/5 load=7.10/24 mem_avail=97G need=20G" (tracker
  ops/tools/lab-capacity.sh). PERF-855-BEN runs its own R4.4 install there (qubes-p855-install, 12 vCPU, 16 GiB).
- Newest devel ISO on qubes.notset.fr/iso-testing: Qubes-devel.202612061907 (same build as EXP-U34's lab).
- Threads checked 14:47 (GitHub snapshot of 10:10Z): QubesOS/qubes-issues#11418 no comments; QubesOS/qubes-core-admin#1041
  last entry our reply of 15 Dec 23:06Z to ben-grande's review. Nothing new; nothing to answer in this lane.
- 14:53 ISO verified in /srv/e2e/u36v/iso (copy of PERF-855-BEN's download): GOODSIG/VALIDSIG
  9B7E61D3BB70C4B1335CE5B67B72A119CCCA57BB on .asc and .DIGESTS.asc, SHA256_MATCH e74fdfb9...7b2a, SHA512_MATCH.
- 14:54 install attempt 1 (autopart without --encrypted): the Qubes installer asked for a LUKS passphrase on hvc0, which the
  file-backed serial can't answer; stopped at 15:00. Attempt 2 at 15:00:54Z with --encrypted (as EXP-U34).
