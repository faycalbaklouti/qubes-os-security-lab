Auto-detect git repositories; always reject HTML pages

The default is now auto: the disposable runs git ls-remote on the URL and
clones it if it answers, otherwise downloads it with curl. A downloaded file
that is an HTML page is rejected in dom0 (e.g. a GitHub repo URL without
.git used to yield the repo's web page).
