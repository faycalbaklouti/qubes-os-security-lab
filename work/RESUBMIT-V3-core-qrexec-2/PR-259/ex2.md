Title: Increase default connection timeout to 10s

The default 5s timeout is okay for normal operations, but sometimes it's
too short if system is under heavy load or just after resume/unpause
(like a preloaded disposable). Increase the default to 10s.
