# Facts for a reply in the review thread of r4985994086 on QubesOS/qubes-core-admin#1047

Ben Grande's inline comment (19 Dec 03:41 UTC), on commit "vm/adminvm: add the virt_mode property", qubes/vm/adminvm.py:
"Cache the result."

What the revision does (the reply is posted after the revision is pushed):
- dom0's virt_mode now caches the first successful read of /sys/hypervisor/guest_type in the AdminVM object, 
   The file is read once
  per qubesd process.
- Dom0's mode can change only on reboot, which restarts qubesd.
- Failed reads return an empty string and are retried on the next access.
- Proof: on the R4.4 nested lab, an audit watch counted qubesd opening the file 7 times over seven reads with the
  previous head and once with this branch. The unit test checks one open over three accesses. Proof page: PROOF_URL.

Length: one or two sentences, then the disclosure line exactly in this form:
Written with AI assistance (cache and tests written by Claude Opus 5.5 and reviewed by GPT 6.3 Astra; reply written by Claude Opus 5.5 and cut by GPT 6.3 Astra).
