REPLACE "without a valid signature, as long as the jcat file lists a matching checksum." WITH "without a valid signature if the jcat file lists a matching checksum." because the shorter condition means the same thing.
REPLACE "The Qubes OS R4.3 packages carry their own check, so they aren't affected." WITH "Qubes OS R4.3 packages are unaffected because they add their own check." because this states the exception and its reason directly.
REPLACE "and it picks the file to check by the item ID." WITH "and selects the file by item ID." because verification is already clear from the command.
DELETE "The jcat-tool check stays." because “also checks” already establishes that the signature check is additional.
REPLACE "A scratch harness covers the rest: it fakes" WITH "A scratch harness fakes" because the following actions explain what the harness covers.
DELETE "The new tests fail on `main`, pass here and fail again with the fix reverted." because the Unit tests fold shows all three results verbatim.
