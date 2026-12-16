1. The Gentoo template builder can accept a stage3 archive whose checksum Gentoo never signed. The report demonstrates this with a dummy archive and links a fix in `qubes-builder-gentoo#15`.

2. Anyone controlling the mirror or network path can substitute an archive that the builder extracts as root. This affects people building their own Gentoo templates on R4.3. The reproduction shows extraction, not a completed template build.

3. The fix switches downloads to HTTPS and reads checksums only from the signed content that GnuPG verified.

4. The current script verifies the signature but searches the entire file for checksums, including unsigned lines. Reading only the verified content closes that gap. HTTPS also protects the download in transit.

5. I’d check that a genuine Gentoo stage3 still builds successfully, how the builder handles the expired signing key shown in the trace, and whether the fix rejects the substituted archive for the stated reason. The proof link still says `PROOF_URL`.

6. “Neither R4.3 template repository lists a Gentoo template ([templates-community](https://yum.qubes-os.org/r4.3/templates-community/rpm/), [templates-community-testing](https://yum.qubes-os.org/r4.3/templates-community-testing/rpm/)).”

   “Written with AI assistance: an AI agent ran the steps and wrote this text, and no person checked them by hand.”

7. There’s no “Testing and verification” section here. I’d open one on the linked PR to see whether a normal build succeeds and how the signing key’s expiration affects the result.
