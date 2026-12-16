1. This is an audit of how Split Browser handles bookmarks saved by a compromised disposable. It confirms that planted bookmarks can open privileged browser pages and that UTF-8 titles can disguise their destinations. Neither live test demonstrated a security breach.

2. Split Browser users who select a planted bookmark can open browser settings or local files in a fresh disposable. Users who enable UTF-8 mode can also be misled into opening an address different from the one they see in the chooser. A compromised disposable can also trigger a login prompt in the persistent qube.

3. The document records the findings, corrects earlier claims and classifies them as low-priority hardening. A prototype opens bookmarks with a null principal and filters control characters and bidi marks. It still misses wide characters. No upstream fix was submitted.

4. The null principal prevented the tested privileged and local addresses from loading while ordinary HTTP bookmarks still worked. The findings stay in the tracker because the user must select the bookmark and neither run demonstrated a security impact beyond the misleading display.

5. I'd check whether the proof supports the distinction between pages that loaded with the system principal and those that loaded with their own principals. I'd also ask what the prototype's second commit does, since the text mentions three changes but explains only two. The untested login scenario matters when assessing the consequences of a misleading bookmark.

6. I would have skimmed these sentences:

   - “Split Browser is an optional contrib package.”
   - “KSM can change timing and memory use, not which principal a page loads with.”
   - “The packages were built as shipped.”
   - “Both runs tested the persistent-side scripts and checked the `sb.js` source on the stock, patched and reverted trees.”
   - “Firefox's bookmark loading code was also reviewed.”
   - “Nothing was fuzzed.”
   - “The user can close it.”
   - “A compromised disposable can already bookmark that address by design.”
   - “The login chooser waits one second by default before showing matches.”
   - “Login field files containing tabs are refused.”
   - “Newlines become carriage returns before autotype.”
   - “`split-browser-cmd` takes an exclusive lock on the command pipe and joins its arguments with tabs.”
   - “Split Browser's desktop entries register only `http` and `https` handlers in the persistent qube.”

7. There is no collapsed “Testing and verification” section in this rendering. I would open one to check the evidence behind the downgrade and the differences between the two live runs. The current “How” and “Checked and found clean” sections contain more detail than I need on a first read.
