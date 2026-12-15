BLOCKING: none

NON-BLOCKING:
- W7/S3, “so its check of the bug could not run” makes the disposable sound like the one running the check. `logs/1000-r44-stock.log:32–49` distinguishes the missing disposable from the named disposable that was tested. [DOCS.md §7](../inputs/prose/DOCS.md#7-accuracy-and-tone) favors making that distinction clear. | “In core-admin#1000, one disposable was gone after qubesd restarted, so the test couldn't check its firewall rules.”

CHOICE: Keep all three update corrections. `254/run.log:50–72` shows two separate downloads, each exiting 0 and retaining one package, with different signing keys. The summary needs the count, the proof needs the installation limit, and the regression table needs the key distinction. The existing links suffice under [SECURITY-WRITING.md §4](../inputs/prose/SECURITY-WRITING.md#4-impact-scaled-to-severity).

VERDICT: ready after the non-blocking changes
