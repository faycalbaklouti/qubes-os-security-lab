# Discarded runs (kept for completeness)

These runs were set up wrongly and are not part of any result:

- blkfront2-patched-invalid-no-device: started right after the 5->4 test left the previous xvdi half-detached
  (the first detach had failed, see xen-blkfront-1/README.md "Afterwards"), so no xvdi existed when the test module ran.
  Rerun on a freshly booted frontend qube: xen-blkfront-2/logs/blkfront2-patched.
- regression-patched-invalid-frontend-not-started: the frontend qube had not started (qvm-start hit the 60 s qrexec timeout).
- regression-patched-invalid-stale-mount: rerun on the qube left over from the previous run, with xvdi still mounted
  from it, so mkfs/dd failed. Rerun after a clean frontend restart: logs/regression-patched.
- blkback1b-stock-invalid-no-loop: the backend qube was rebooted and /dev/loop0 was not set up again.
