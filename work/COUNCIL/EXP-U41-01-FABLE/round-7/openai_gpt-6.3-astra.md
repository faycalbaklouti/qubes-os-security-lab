BLOCKING: none

NON-BLOCKING:
- `README.md:138` (W7, S3, T7): “It was on at the KVM host, read there after the runs” leaves the observation time awkwardly attached. The new log establishes the host reading at 22:55 UTC, after cleanup at 20:44 UTC. The dom0 logs establish their own readings separately. [Documentation norms, section 7](inputs/prose/DOCS.md#7-accuracy-and-tone) favor precise limits. | “After the runs, the KVM host reported `ksm_run=1` ([kvm-host-ksm.log](live/kvm-host-ksm.log)).” Change “each live log” to “each dom0 log” to exclude the new host log explicitly.
- `README.md:138`: The revised timing sentence distinguishes recorded measurements from what determines the result. `01-vfs.log:41-42`, `run-pr.log:131` and `run-pr-fix9963.log:114` support that distinction. [Security writing norms, section 4](inputs/prose/SECURITY-WRITING.md#4-impact-scaled-to-severity) favor stating the limits of a demonstration. | Keep the sentence and the host log link in Limits.
- `README.md:3`: Naming `b4f3f4ce` adds an identifier but confines the claim to the revision recorded in `unit-pr.log:1` and `CONTEXT.md:13`. Maintainers ask for the precise version when a release alone is insufficient ([#11086](https://github.com/QubesOS/qubes-issues/issues/11086)). | Keep the tested head after the main clause.
- `README.md:20,72`: The permalink points to the existing feature and tag handlers at the stated base revision. It lets reviewers check the precedent without another explanation in the comment, consistent with [#905](https://github.com/QubesOS/qubes-core-admin/pull/905). ([raw.githubusercontent.com](https://raw.githubusercontent.com/QubesOS/qubes-core-admin/16d5a7333423497c0dcfd4ced50a69e958b0743b/qubes/ext/admin.py)) | Keep the permalink.
- `comment.md:16`: The reordered disclosure matches `README.md:140` exactly in roles and models. Both style checks returned zero failures. Their sole S6 warnings concern the mandatory disclosure lines. [#338](https://github.com/QubesOS/qubes-desktop-linux-manager/pull/338) supports identifying what AI did; the exact ordering comes from D2.1. | Keep the required form and order.

CHOICE: Keep the tested revision and source references on the proof page, with the host reading explicitly dated relative to the runs. This preserves the evidence without lengthening the comment.

VERDICT: ready after the non-blocking changes
