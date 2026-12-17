1. This explains why the disposable preload test failed on 4.3.55 and why 29 later tests also had teardown failures. It proposes fixing the race on release4.3 without backporting main’s startup cancellation changes.

2. When the preload limit drops while a disposable is starting, qubesd can remove it from its list before the domain exists. The disposable then starts and keeps running untracked, with its volumes still in use. This affects users of preloaded disposables on 4.3.55.

3. The proposed fix keeps #1005 and makes `cleanup()` take the startup lock, as `admin.vm.Remove` does. Cleanup waits for startup to finish before removing the disposable.

4. Backporting startup cancellation introduced hangs, leftover volumes and a paused net qube in the author's tests. Waiting for startup avoids changing cancellation behavior on the stable branch.

5. I'd check whether any caller already holds the startup lock when it calls `cleanup()`, particularly after a failed start. I'd also want a regression test that verifies the domain, qubesd entry and volumes are all gone, and clarification of which failures remained in the patched run.

6. I skimmed these sentences:
   - “The run had 61 failures in 40 tests.”
   - “Our backport qubes-core-admin#1005 took "Give insightful name to domain removal method" and "Skip cleanup of named disposables" from your qubes-core-admin#867.”
   - “It left out "Cancel startup on request for domain to stop", "Shield start cleanup from cancellation" and "Skip halted exception on kill if cancelled start".”
   - “Written with AI assistance (log analysis, tests and text by Claude Opus 5.5, reviewed by GPT 6.3 Astra).”

7. There’s no “Testing and verification” section in this reply. I'd open it in the forthcoming PR to check the before and after results, especially whether the original race and subsequent teardown failures disappeared.
