
## Superseded: Xen published this bug as XSA-552 (2026-12-15, lane XEN-KITS-PUBLIC, Claude Opus 5.5)

Do not send this kit or any report on it. Xen published this race as XSA-552 v1 on 15 December 2026 at 19:21 UTC
("x86: race between update and replacement of a vCPU's time area", xen-devel archive msg01167), with the fix in
xen.git staging commits 0f55dac2b9 and 63ff34b475. The patchless report `XEN-KITS-PUBLIC/vcpu-time/mail.txt` is
withdrawn and has no queue item (`XEN-KITS-PUBLIC/vcpu-time/WITHDRAWN.md`). Verdict and grounds:
`XEN-KITS-PUBLIC/VERDICTS.md`. The claim in `JUDGE-QUEUE/claimed/XKe2e2-xen-02-vcpu-time-remote-update` can stay;
no judge should process `items/XKe2e2-xen-02-vcpu-time-remote-update.json`.
