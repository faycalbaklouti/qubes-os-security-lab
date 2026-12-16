DELETE " as small bugs" because the `bug:low` tag already gives their priority.
REPLACE "If a template switch changes the UID or GID of the user" WITH "If a template switch changes the user's UID or GID" because the possessive is shorter.
DELETE "The function moved its owner to UID 1000." because the table immediately below shows the target's new owner.
REPLACE "The last two lines compare prefix removal and decoding on one sample URI, not a Nautilus run." WITH "The last two lines compare prefix removal and decoding on one URI, without running Nautilus." because the shorter wording keeps the test limitation.
REPLACE "The verifier reviewed the source without rerunning the tests:" WITH "The verifier read the source but didn't rerun the tests:" because it avoids repeating the heading's wording.
REPLACE "Both are unchanged on `main` (`573c5c05`, 16 December)." WITH "On `main` (`573c5c05`, 16 December):" because the next two sentences already say what remains unchanged.
REPLACE "No result here depends on timing or memory accounting." WITH "No result depends on timing or memory accounting." because "here" adds nothing.
REPLACE "the same checks run outside Qubes." WITH "the same checks outside Qubes." because the file description already identifies the test output.
DELETE ": the patch" because the linked filename already identifies the patch.
