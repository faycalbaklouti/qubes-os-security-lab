1. The Gentoo template builder can accept a stage3 archive whose checksum Gentoo never signed. The report demonstrates this with a dummy archive and points to a fix that rejects it.

2. Anyone controlling a mirror or the download path can substitute the archive that the builder extracts as root. This affects people building their own Gentoo templates, not users installing templates from the R4.3 repositories.

3. The linked PR switches downloads to HTTPS and reads checksums only from the content whose signature was verified.

4. The current signature check and checksum lookup cover different parts of the file. Reading only verified content closes that gap even if the mirror itself is compromised.

5. I’d check that a legitimate stage3 still builds, that a missing signed checksum stops extraction, and whether the expired signing key shown in the trace affects the result. I’d also want to know whether the fix was tested in a full template build.

6. I would have skimmed these sentences:
   - “A local web server supplies the dummy stage3 and its `.DIGESTS`.”
   - “Neither R4.3 template repository lists a Gentoo template ([templates-community](https://yum.qubes-os.org/r4.3/templates-community/rpm/), [templates-community-testing](https://yum.qubes-os.org/r4.3/templates-community-testing/rpm/)).”
   - “Written with AI assistance: AI agents found the bug, ran the steps and wrote this text, and no person checked them by hand.”

7. There is no “Testing and verification” section in the rendered issue. I’d open the linked proof to check the signing-key output and see whether it includes a successful build with a legitimate archive.
