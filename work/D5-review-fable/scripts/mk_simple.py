#!/usr/bin/python3
"""Build the simpler alternative (no hold) from the PR #16 head file: og-pr16 -> og-simple."""
src = "og-pr16/usr/lib/onion-grater"
dst = "og-simple/usr/lib/onion-grater"
s = open(src, encoding="utf-8").read()


def sub(old, new):
    global s
    assert s.count(old) == 1, (old, s.count(old))
    s = s.replace(old, new)


sub("import argparse\nimport contextlib\n", "import argparse\nimport collections\nimport contextlib\n")
sub("CLIENT_OWNED_ONIONS: dict[str, set[str]] = {}\n",
    "CLIENT_OWNED_ONIONS: dict[str, set[str]] = {}\n"
    "# The onion services each client last asked for with HSFETCH.\n"
    "MAX_FETCHED_ONIONS = 1000\n"
    "CLIENT_FETCHED_ONIONS: dict[str, collections.deque[str]] = {}\n")
sub("""        elif (
            self.owner_key is not None
            and upper_line.startswith("DEL_ONION ")
""", """        elif (
            self.owner_key is not None
            and upper_line.startswith("HSFETCH ")
            and response.startswith("250")
        ):
            # Tor only accepts a bare v3 address here, and prints it in
            # lower case in the HS_DESC events of the lookup.
            with OWNED_ONIONS_LOCK:
                CLIENT_FETCHED_ONIONS.setdefault(
                    self.owner_key, collections.deque(maxlen=MAX_FETCHED_ONIONS)
                ).append(line.split()[1].lower())
        elif (
            self.owner_key is not None
            and upper_line.startswith("DEL_ONION ")
""")
sub("""    def event_cb(self, event, event_rewriter=None):
""", """    def is_my_hs_desc_event(self, event) -> bool:
        # HSFETCH only entitles a qube to the events of a lookup. CREATED,
        # UPLOAD and UPLOADED would tell it that another qube on this
        # gateway hosts the onion service.
        is_lookup = isinstance(
            event, stem.response.events.HSDescContentEvent
        ) or event.action in [
            stem.HSDescAction.REQUESTED,
            stem.HSDescAction.RECEIVED,
            stem.HSDescAction.FAILED,
        ]
        with OWNED_ONIONS_LOCK:
            return event.address in CLIENT_OWNED_ONIONS.get(self.owner_key, ()) or (
                is_lookup
                and event.address in CLIENT_FETCHED_ONIONS.get(self.owner_key, ())
            )

    def event_cb(self, event, event_rewriter=None):
        # Tor sends HS_DESC events about every onion service it publishes
        # or looks up to every subscriber, so only pass on events about
        # onion services this qube added and about its own HSFETCH lookups.
        if (
            not GLOBAL_ARGS.disable_filtering
            and self.owner_key is not None
            and isinstance(
                event,
                (
                    stem.response.events.HSDescEvent,
                    stem.response.events.HSDescContentEvent,
                ),
            )
            and not self.is_my_hs_desc_event(event)
        ):
            if GLOBAL_ARGS.debug:
                self.debug_log(
                    "dropped restricted HS_DESC event: " + event.raw_content()
                )
            return
""")
open(dst, "w", encoding="utf-8").write(s)
