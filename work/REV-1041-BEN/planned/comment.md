Agreed: the new tags would affect qrexec policy at the next start anyway, so this is mostly usability.

I think the Whonix and Kicksecure extensions should defer their tag update themselves. Their `property-set:template` handler could skip a qube that isn't halted, because core-admin then defers the template change. The same handler already runs on `property-reset:active_template`, which core-admin fires when the deferred change applies at shutdown. That also covers switching a running Kicksecure qube to Whonix-Workstation.

If the Whonix developers want to forbid switching a running Whonix-Workstation to a template without the `whonix-ws` feature, the Whonix extension could still refuse that change in `pre-set`.

Should I close this PR and leave the fix to the extensions?

Written with AI assistance (reply drafted by Claude Opus 5.5, checked by GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon).
