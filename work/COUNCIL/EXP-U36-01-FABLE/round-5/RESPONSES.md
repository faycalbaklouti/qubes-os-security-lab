# Responses to council round 5 (shape), EXP-U36-01-FABLE

Tree reviewed: 38f107f496626a5c92541174a4bcc3f8f54e8b49 (TREE.txt in this folder). The code and test were written by Claude Fable 5.2.

Valid critiques: GPT 6.3 Astra (ship), Gemini 4 Neon (ship) and Gemini 4 Carbon (ship). These are two families other than the author's. The Claude Opus 5.5 slot returned an empty answer after 26 s, so it isn't counted or credited.

None of the three critics asked to remove or shrink anything, and none had a blocking or non-blocking point. Their answers to the five questions agree:

1. Smallest change: record the template in use in `property-pre-set:template`. The diff does only that.
2. Owner: the module-level helpers in `qubes/vm/appvm.py`. The repeated equality and power-state checks guard different event phases, so they stay.
3. Helpers: `property_is_default`, the existing template-lifecycle helpers and the `defer_tpl` fixture are reused. An instance handler added with `add_handler` would run after the class handlers and so couldn't test the order.
4. Nothing to delete: the refusal-branch assertion and the extension-handler assertions each test a behaviour, not a guard.
5. Beyond the bug: on the first change, `property-set:active_template` now carries the template in use as `oldvalue`, where it carried the new template before. The order of the events clients receive is unchanged. The known limit is recorded in PLAN.md: a later pre-set handler that refused the change would leave `active_template` set equal to `template`, and no such handler exists today.

After this round, the commit message changed again (round 4, GPT 7), but the tree didn't. The shape-reviewed head was b5ea6354446a661dbafa12a846dcdcb6bfbd9f8a; the head is now 539b9d4032a9e29577b427add086c0d3bd8581c2, with the same tree 38f107f4. `finalize.sh issue <N>` changes the message once more, for the issue line, and checks that the tree stays 38f107f4.
