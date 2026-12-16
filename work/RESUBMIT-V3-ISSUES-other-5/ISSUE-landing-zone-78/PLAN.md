# PLAN (author: Claude Opus 5.5)

## Problem
The body leads with a code expression, has a verbatim 20-line build log fold, and claims landing-zone is superseded, which no linked page shows. The reader needs: PCR 18 measures the wrong bytes, the one line, the one-character fix.

## Options for the text
A. Three to five sentences: symptom (PCR 18 measures stack bytes, not the MBI), cause permalink, fix, what was and wasn't tested, one fold with the two harness lines; retitle to the symptom.
B. Same plus the steps/expected/actual layout. Steps would be a harness nobody can paste, so the headings would be thin.
C. Keep the current title (code expression) and only cut the build log.

## What the maintainers prefer
landing-zone issues by its maintainer (#32, #35) are short plain paragraphs without headings. Title rule D3.3: the symptom, not the code.

## Choice
A, with the decisive harness lines in one fold and the build log left on the proof page.

## Decision after round 1
Option A amended: short description, cause line, fix, recorded harness lines in one fold, scope sentence. Examples #32/#35 are enhancements with a Description heading; they set no bug-report format.
