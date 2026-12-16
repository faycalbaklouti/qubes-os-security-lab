1. This reports several ways a misbehaving Xen network peer can disrupt `mirage-net-xen`. A harness showed the backend accepting twice as many outstanding RX requests as the ring has slots, alongside separate problems with error handling and TX responses.

2. The backend can accumulate outstanding RX requests beyond the ring capacity. Invalid peer input can also terminate `Netif.listen`, leave the TX ring short of a response, or trigger an asynchronous exception. Both frontend and backend users are affected in the harness. The impact on a running unikernel or Qubes firewall is unverified.

3. Not stated. The author links proposed patches but doesn't describe what they change.

4. Not stated. The report explains the missing ring bound but doesn't explain the proposed fixes.

5. I'd ask which checks belong in `shared-memory-ring` and which belong in `mirage-net-xen`. I'd also want to see how the patches handle invalid requests without losing ring synchronization, whether ordinary traffic still works on Xen, and whether the separate error-handling problems warrant separate PRs.

6. I would have skimmed these sentences:

   > The harness compiles mirage-net-xen 2.1.9 (`03d7ac1`, current HEAD) and shared-memory-ring 3.2.1.

   > The patches pass all checks and are for discussion.

   > Written with AI assistance: AI models found these by code reading, wrote and ran the harness, and wrote this text, and nobody re-ran the harness by hand.

7. There is no “Testing and verification” section. I'd open “Harness output, three configurations” to see which failures persist with shared-memory-ring#46 and which the proposed patches resolve.
