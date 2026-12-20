1. The reply explains why the redirect needs the RemoteVM’s name rather than `self.target`. After a UUID-based policy redirect, `self.target` still holds the UUID, which the relay can’t resolve.

2. Callers redirected to a RemoteVM by UUID would have their calls refused if the code used `self.target`. Whether that happens today is not stated.

3. It keeps the RemoteVM’s name for the relay lookup.

4. The relay looks up RemoteVMs by name only. Using `self.target` also fails the UUID redirect test.

5. I’d check that the test exercises an actual `allow target=uuid:...` redirect and that both name-based and UUID-based redirects reach the intended RemoteVM.

6. “Written with AI assistance (test runs by Claude Opus 5.5, reply drafted by Claude Opus 5.5, checked by GPT 6.3 Astra).”

7. No such section appears in the reply. I’d open it in the PR to check the UUID redirect test results.
