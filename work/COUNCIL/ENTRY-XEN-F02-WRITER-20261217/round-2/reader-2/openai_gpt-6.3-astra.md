1. On Qubes OS R4.4 development builds, an ordinary user in one qube can observe when other qubes stop and learn their domain IDs. Xen deliberately changed this permission, and the report asks whether Qubes should retain R4.3's stricter policy.

2. Users who expect qube activity to remain private from other qubes can have shutdown times and domain IDs exposed, even for disposables. The report demonstrates no disclosure of names, data or memory contents, and makes no security vulnerability claim.

3. It documents the behavior and compares both releases. Restoring the dom0-only permission at runtime stopped the observed events. No permanent fix is proposed or shipped.

4. The permission change isolates the cause without rebuilding Xen. Upstream allows these events so guests can detect stale permissions. Whether Qubes should give up that functionality is an open policy question.

5. I'd check whether the claim about every other qube is justified by the limited watch range, and distinguish event receipt time from actual shutdown time. Before adopting the restriction, I'd also want to know which guests or stubdomains depend on these notifications.

6. I skimmed these sentences:

   - “Upstream commit [`258263a4fb`] added that.”
   - “KSM doesn't affect which domains receive watch events.”
   - “The logs and scripts are copies of the runs' own files with two edits.”
   - “In the R4.4 log, two lines that described our lab image are replaced by one shortened note.”
   - “The crash log lost a trailing line with the exit code of our remote shell.”
   - “Counts come from completed assistant messages in the session transcripts.”

7. There is no collapsed “Testing and verification” section. The results, environment and limitations are already visible. I'd open the linked R4.4 log to check the evidence behind the permission change.
