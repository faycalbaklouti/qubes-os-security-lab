DELETE "What QEMU does with the mismatch comes from reading its source." because the paragraph describing QEMU's behaviour already identifies source reading as the evidence.
DELETE ", as the notes below each command say" because the notes immediately follow.
REPLACE "Each command was run as written on the systems that the [check record][checks] lists." WITH "Each command ran as written on the systems in the [check record][checks]." because the shorter sentence keeps the test scope and proof link.
REPLACE "The [fix][patch] of this audit adds 11 lines." WITH "The audit's [fix][patch] adds 11 lines." because the possessive removes unnecessary words.
DELETE "The audit ran in three passes." because the numbered list immediately describes all three.
REPLACE "The numbers are the ones the audit gave its findings. The table puts the security issue first." WITH "The table lists the security issue first and keeps the original finding numbers." because one sentence explains the numbering and order.
REPLACE "The first pass's prototype fix was replaced by a fix that was written again and reviewed, in the form the msm and asahi renderers use." WITH "A reviewed rewrite following the msm and asahi renderers replaced the original prototype." because this keeps the correction and its basis without repeating the word fix.
DELETE "Each row names a candidate and what stops it." because the table headings already say this.
REPLACE "This is the harness tier: no guest ran, and target 2 replaces libdrm with a mock." WITH "No guest ran, and target 2 mocks libdrm." because the test limits are clearer without the internal classification.
DELETE "All 21 run clean with the fixes and the larger mock." because the paragraph below the table gives the same result and identifies the fixes.
REPLACE "The fake compositor answers every message the same way. A real compositor's replies were not modelled." WITH "The fake compositor gives every message the same reply rather than modelling a real compositor." because both sentences describe the same limitation.
DELETE "This folder also records where each audited branch stood during the audit and at publication." because the Heads table already identifies both points in time.
REPLACE "The names searched were `virtgpu`, `vhost`, `virglrenderer`, `rutabaga`, `cross-domain` and `wl-cross`, anywhere in a package name." WITH "The search matched `virtgpu`, `vhost`, `virglrenderer`, `rutabaga`, `cross-domain` or `wl-cross` anywhere in package names." because this states the matching rule directly.
DELETE "It is the code that ran in these tests." because the Xen proof's file list already identifies the tested prototype.
REPLACE "These steps describe what the runs did. They weren't repeated for this page." WITH "These steps weren't rerun for this page." because the heading already explains their purpose.
REPLACE "The copy here comes from the session record of the verification pass, where the script is stored in full." WITH "The full script was recovered from the verification session record." because this preserves the origin of the recovered script.
DELETE "The verification pass showed otherwise." because the next sentence gives the result that disproves the original claim.
REPLACE "That was found by reading the code. No run shows it." WITH "Only source inspection showed this." because this keeps the distinction between reading the code and running it.
REPLACE "The first attempt of this part failed to build (`exit=127`)." WITH "The first build failed (`exit=127`)." because the surrounding log entry identifies the run.
REPLACE "They are the code that ran in these tests, not proposed patches." WITH "These are tested prototypes, not proposed patches." because this states the status directly.
REPLACE "A device server built against 1.3.0 would carry them, so this page is a note for whoever packages the VirtIO-GPU device server." WITH "A VirtIO-GPU device server built against 1.3.0 would inherit both bugs." because the Kind row already identifies this as a packaging note.
REPLACE "The same log runs the input on 1.3.0 with only 9368c896 applied, where it runs clean." WITH "The same log shows a clean run on 1.3.0 with only 9368c896 applied." because the shorter sentence keeps the exact test scope.
DELETE "Only the two above were run." because the Not tested section explicitly says the other commits were read but not run.
DELETE "`-ww` matters." because the next sentence demonstrates why the option matters.
REPLACE "The archive of the virglrenderer-devel list shows no month after September 2026." WITH "The virglrenderer-devel archive ends in September 2026." because the shorter wording preserves the archive cutoff.
REPLACE "All runs are harness runs on a build host without a GPU, on 14 December 2026, with KSM on." WITH "All harness runs took place on 14 December 2026 on a build host without a GPU, with KSM on." because this removes the repeated word runs while retaining the environment and date.
REPLACE "It is the code that ran in these tests, not a proposed patch." WITH "This is a tested prototype, not a proposed patch." because this states the status directly.
REPLACE "The patch file still carries a `Co-authored-by` trailer of a tool, which a proposed patch wouldn't." WITH "A proposed patch would omit the prototype's tool-generated `Co-authored-by` trailer." because this keeps the distinction without the extra clause.
