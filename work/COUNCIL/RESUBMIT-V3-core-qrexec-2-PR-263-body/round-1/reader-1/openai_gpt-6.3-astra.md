1. A compromised qube can redirect a call to a different RemoteVM than the one the user or policy selected, provided both share a relay. The same target handling bug also breaks ordinary file copies to RemoteVMs selected in the prompt.

2. Users with multiple RemoteVMs sharing a relay can send a file to the wrong destination while dom0 logs the intended one. Users who run `qvm-copy <file>` and select a RemoteVM get “Request refused”. Default installations have no RemoteVMs.

3. `AllowResolution.execute()` puts the resolved target's name in the transport RPC argument instead of the caller's requested target. This also allows requests that identify a RemoteVM by UUID.

4. Policy resolution already determines the destination. The relay needs that destination's name because it looks up RemoteVMs by name, not UUID.

5. I'd check that `ask` and `allow target=` both deliver to the resolved destination and that the dom0 log agrees with the actual recipient. I'd also check UUID resolution, `@default`, explicit denials, and whether the relay itself needs any changes. The last sentence leaves that unclear.

6. I would have skimmed these sentences:
   - “The same happened with `allow target=`, by name and by UUID.”
   - “Written with AI assistance: AI models found the redirect case, wrote the patch, the tests and this text, and ran all tests, with nothing checked by hand.”

7. Yes. I'd want to see evidence from both receiving RemoteVMs, since the dom0 log alone can't establish where the file went. I'd also check that the original file copy failure is covered.
