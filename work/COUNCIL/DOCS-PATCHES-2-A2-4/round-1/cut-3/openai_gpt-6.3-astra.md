REPLACE "These patches fix C userspace components of Qubes OS 4.3:" WITH "The Qubes OS 4.3 fixes cover" because the title already identifies the C userspace components.
REPLACE "Two of them are fixed upstream: the QubesDB header leak, and the missing border, which shipped with QSB-128." WITH "Upstream fixed the QubesDB header leak and the missing border (QSB-128)." because the two fixes can be named directly.
REPLACE "Each fix failed a deterministic AddressSanitizer, UndefinedBehaviorSanitizer, LeakSanitizer or MemorySanitizer test against the real production source before the patch and passed it after." WITH "For each patch, the production source failed a deterministic ASan, UBSan, LSan or MSan test before the fix and passed it after." because the test table already uses these abbreviations.
REPLACE "All of them went through a hostile adversarial review" WITH "All patches underwent adversarial review" because “hostile” repeats “adversarial.”
REPLACE "The pull request has only the one-line allocation fix; `11330a` also fixes the empty item" WITH "The PR contains only the one-line allocation fix; `11330a` also fixes the empty item" because the linked pull request is already identified.
REPLACE "The bundled issues of the first report changed after it." WITH "The original bundled issues were narrowed." because the next sentence gives their current scope.
REPLACE "How each patch was shown" WITH "How patches were tested" because the table describes tests.
REPLACE "All three are kept for older `main` trees, and so that links keep working." WITH "All three remain for older `main` trees and existing links." because both reasons fit in one phrase.
REPLACE "files instead, which apply directly onto `ec67cc96a3`." WITH "files directly on `ec67cc96a3`." because the preceding instruction already says which files to use.
DELETE "For the full stack on top of this folder, see:" because the heading introduces the same list.
REPLACE "Check the files with `sha256sum -c SHA256SUMS.txt`." WITH "`sha256sum -c SHA256SUMS.txt`" because the Checksums heading already explains the command.
