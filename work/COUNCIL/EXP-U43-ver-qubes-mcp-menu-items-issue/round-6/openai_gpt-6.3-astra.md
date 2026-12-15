BLOCKING:
- T7: “dom0 recolours the file in place, at the same path, so it creates no file.” | `proof-page.md`, “The bound”, establishes that source and destination coincide in the two tested calls. It does not establish that the operation never creates a file. The traces record changes to existing files only. `SECURITY-WRITING.md` §4 requires limits as precise as the demonstrated effect. | Replace with “In both calls dom0 recoloured an existing PNG in place. Neither run demonstrated code execution.” Use the same wording in the proof page in place of “The run showed no new file and no code execution.”
- S2, W1: “On stock Qubes only dom0 or a qube with Admin API access can set this feature, so that code trusts the value.” | The revised subject triggers the S2 detector. Admin API permissions also apply to individual calls and targets; access alone does not grant permission to set that feature. `DOCS.md` §§6–7 calls for precise terminology. ([doc.qubes-os.org](https://doc.qubes-os.org/en/latest/developer/services/admin-api.html?utm_source=openai)) | Replace with “On stock Qubes OS, a qube needs permission to set this feature through the Admin API. The menu code trusts the value.” Use the first sentence with `menu-items` in place of “this feature” on the proof page.

NON-BLOCKING:
- W4, S4, T7: The prototype rule and observed acceptance are now separate. The normal-use trace supports the named example. | Keep the distinction and the combined-build qualification (`SECURITY-WRITING.md` §4).
- W7, W9, T2: The revised colour, directory and reproduction sentences identify their referents consistently. | Keep the wording (`DOCS.md` §6).
- W4, T7: The conditional explanation of `default-menu-items` distinguishes an inference from a tested result. | Keep “should reach” and the explicit testing limit (`ISSUES.md` §8, example #11250).
- S6: The reviewer list accounts for the valid Fable review recorded in `RESPONSES-round-5.md`. | Retain the required disclosure despite the mechanical warning. D2.1 requires the complete model list; `PRS.md` §7 supports keeping disclosure at the end.

CHOICE: Check both menu features rather than remove them. The existing allowlist deliberately permits both, and the prototype preserved a legitimate value. Validation preserves that use while enforcing the stated boundary (`services.py:45–48`, linked in the issue). This is an inference from the repository’s design, not a documented maintainer preference for the prototype’s stricter naming rule.

VERDICT: blocks submission
