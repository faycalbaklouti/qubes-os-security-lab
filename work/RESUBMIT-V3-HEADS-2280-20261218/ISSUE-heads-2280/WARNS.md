# style-check WARNs on the final body (one sentence each)

Command: `style-check --kind issue --repo linuxboot/heads --title "<live title>" body.md` -> 0 FAIL, 11 WARN. Output: style-check-final.txt.

1. S11 parenthetical, line 3 ("Stock and patched ... ROMs"): untouched live paragraph 2, kept so the text the maintainer works from in #2295 doesn't move.
2. W11 identifier density, line 3: same untouched paragraph; the ROM name and versions identify the tested build.
3. W11, line 5 (numbered problem 1): untouched cause pointer whose file:line list #2295's commits follow.
4. W11, line 6 (numbered problem 2, first sentence): untouched, as in 3.
5. W11, line 6 (numbered problem 2, second sentence): untouched, as in 3.
6. W11, line 7 (numbered problem 3): untouched, as in 3.
7. W11, line 49 (01-heads.patch bullet): untouched patch description.
8. W11, line 50 (02-heads.patch bullet): untouched patch description.
9. W11, line 52 (Regression checks): untouched regression result.
10. S11 parenthetical, line 54 (Not tested): untouched limitation line.
11. S6 long sentence, last line: the disclosure must be one sentence (`Written with AI assistance: <one sentence>.`), so it can't be split.
