# RESPONSES, 11321 prose round 3 (title.txt and body.md), RESULT: clean

- Title: the one cut was taken. Final title: "Existing connections survive a new firewall rule blocking a port range or ICMP [sec:mid]".
- Body: all 4 cuts were taken (cut-body.md), with one restoration. The cut "Reproduced on bare-metal Qubes OS 4.3.2: the existing TCP connection to port 18080 still carried data and ping still got replies. A new connection to the same port was refused." -> "A new TCP connection to port 18080 was refused." removed what was shown, which is one of the four security grounds. Those two sentences go back word for word, as round 2 judged them clean. Nothing else differs from cut-body.md.
- Reader answer 6 quoted "A new TCP connection to port 18080 was refused." (it is now back inside the restored sentence pair, which holds the shown result) and the disclosure sentence (always stays).
- style-check on the final title and body: 0 failures, 1 warning (W11 on the release line; the package version and the firewall qube are the release facts).
