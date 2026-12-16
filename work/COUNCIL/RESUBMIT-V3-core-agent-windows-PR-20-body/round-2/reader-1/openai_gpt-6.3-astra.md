1. This restricts which URLs `open-url` will open and limits the length of an input line. The author classifies it as a medium-priority security fix.

2. Not stated.

3. It allows only HTTP, HTTPS and FTP URLs and sets a maximum line length.

4. Not stated.

5. Which inputs are accepted today, who controls them, and what security impact follows? Why retain FTP? What is the length limit, and does the handler reject an overlong URL rather than open a truncated one?

6. None.

7. Yes. I'd want to see that disallowed schemes and overlong URLs are rejected and ordinary URLs still open. No “Testing and verification” section is visible in the supplied text.
