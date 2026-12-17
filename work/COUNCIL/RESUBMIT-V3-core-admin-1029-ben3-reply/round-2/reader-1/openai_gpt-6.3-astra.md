1. The PR changes how qubesd handles libvirt errors when switching the default net qube. It stays a draft because a qube whose detach fails can retain its old network connection, and the author wants a decision on whether to block that traffic.

2. A failed detach stops the loop, leaving later qubes on the old net qube. Users who set the default to `none` can also have a qube retain its old interface. Reapplying the same default doesn't retry the detach.

3. The handler catches and logs each qube's libvirt error, continues processing the remaining qubes, and lets the Admin API call return and save the new default.

4. The existing `on_domain_started_net()` handler already treats attach errors this way. One qube's failure shouldn't prevent the others from switching.

5. Can the failed qube still send traffic through the old net qube after the default is set to `none`? How does the caller learn that the change only partially succeeded, and how can the user retry the detach?

6. “Written with AI assistance (change, tests and live runs by Claude Opus 5.5 and reviewed by GPT 6.3 Astra, reply drafted by Claude Opus 5.5 and trimmed by GPT 6.3 Astra).”

7. Yes. I'd want to see whether the live test checked actual traffic after a failed detach, as well as whether the remaining qubes switched. There's no “Testing and verification” section in this reply.
