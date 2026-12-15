## Titles: not changed, proposals for a separate decision

The brief allows a title change only where the kind tag changed. The three kind changes (#11363, #11364 and #11372 to `[sec:mid]`) were applied live on 14 Dec 21:05 UTC by the cross-family kind review (SEC-KIND-XFAM, judge JQ-SECKIND-CLOSE), so no queue item of this lane changes a title. In round 1 the critics objected to titles written by Gemini models staying live, and the 14 Dec checker warns on component prefixes. These proposals by Claude Fable 5.2 are left for the orchestrator to decide (each rename is a visible event on the issue, and maintainers label by title):

| Issue | Live title (writer) | Proposed title |
|---|---|---|
| #11365 | Starting a clone of a qube with a manually set IP overwrites the running source qube's NetVM firewall rules [bug:low] (Gemini 4 Carbon, renamed by Claude Opus 5.5 on 14 Dec) | Qubes with the same manually set IP overwrite each other's firewall rules [bug:low] |
| #11366 | split-gpg2: missing OpenPGP key-usage check allows signing with RSA [S] subkey via PKDECRYPT [sec:mid] (Gemini 4 Carbon) | Client qube can get split-gpg2 signatures without the signing prompt [sec:mid] |
| #11368 | pacat-simple-vchan: detached qube keeps capturing live microphone audio by stalling vchan port 4714 [sec:high] (Gemini 4 Neon) | A qube can get audio recorded after its microphone is detached [sec:high] |
| #11369 | Evaluate default Xen microarchitectural mitigations on modern x86_64 CPUs [feat:mid] (Gemini 4 Neon) | Review Xen defaults that let one qube observe CPU activity of another [feat:mid] |
| #11371 | DispVM created from template with non-default guivm/audiovm keeps system-default protected tags [bug:mid] (Gemini 4 Neon) | New disposable keeps the tags of the default interface and audio qubes [bug:mid] |
| #11372 | Preloaded disposables keep stale firewall rules and tags after template changes [sec:mid] (Gemini 4 Neon, tag by Claude Opus 5.5) | Preloaded disposables ignore later firewall changes to their template [sec:mid] |

The titles of #11363 and #11364 are Claude Opus 5.5's (SEC-KIND-XFAM), so there is no proposal for them.

## Open points for other judges

- #11368 carries `[sec:high]` while maintainers left `P: default`. A round-1 critic (Claude Opus 5.5) questioned `:high`: attaching the microphone is opt-in, and no maintainer raised the priority. SEC-KIND-XFAM has no verdict for #11368, so the tag stays as it is for the skeptical priority judge.
- #11369 keeps `[feat:mid]` next to the maintainers' `security` label. Reason: the issue asks Qubes OS to evaluate defaults; the runs show activity signals and a channel between cooperating qubes, not data of another qube being read.
- #11369: ryrona2 (community member, not a maintainer) commented on 15 Dec 08:45 UTC that the AI-written text is very hard to understand, and offered to test on a 12th generation Intel laptop with E-cores. The new body is shorter and plainer. A reply to the offer is owed by the comment workflow, not this body edit; no reply is queued here.
- #11369: the body links the re-check record of lane EXP-U57 (PROOF_URL), the same folder that EXP-U57's queued comment edit (`EXP-U57-comment-7690500383-edit`) publishes. Publish it once. Our comment on the issue still says that the `performance` preset closes the frequency channel, which the re-check refutes; the body edit and that comment edit belong together.

## Style checker WARNs, one sentence each

- S6 on the `Models used:` line (all eight): the disclosure is one line by convention, so it stays one sentence.
- Title component prefix on #11366 and #11368: titles are not part of this edit (see above).
- Proof READMEs (`--kind issue --repo faycalbaklouti/qubes-os-security-lab`, 0 FAIL each): `lead` on the three READMEs of this lane names the issue they record, which is the point of each page; W11 and W12 on two sentences of the #11366 README name the two stand-in programs and the two outputs a reader needs to tell apart. The READMEs are unchanged since 14 Dec.
