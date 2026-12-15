Agreed: the qube gets that access at its next start anyway, so this is mostly usability.

I think the deferral belongs in the two add-ons instead of core-admin. Their `property-set:template` handler could skip a qube that isn't halted, because core-admin then defers the change. The same handler already runs on `property-reset:active_template`, which core-admin fires when the deferred change applies at shutdown. That also covers switching a running Kicksecure qube to Whonix-Workstation, and core-admin stays as it is.

The Whonix add-on could still refuse in `pre-set` to switch a running Whonix-Workstation to a non-Whonix template, if the Whonix developers don't want that.

Should I close this PR and leave the tag change to the add-ons?

Written with AI assistance (reply drafted by Claude Opus 5.5, checked by GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon).
