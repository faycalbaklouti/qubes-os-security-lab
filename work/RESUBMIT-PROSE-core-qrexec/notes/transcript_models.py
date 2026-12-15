import collections
import json
import sys


def main(path):
    counts = collections.Counter()
    first = last = None
    for line in open(path, encoding="utf-8", errors="replace"):
        if not line.startswith("{") or '"message_end"' not in line:
            continue
        try:
            event = json.loads(line)
        except ValueError:
            continue
        message = event.get("message") or {}
        if event.get("type") != "message_end" or message.get("role") != "assistant":
            continue
        stamp = message.get("timestamp")
        first = first or stamp
        last = stamp or last
        counts[(message.get("provider"), message.get("model"), message.get("stopReason"))] += 1
    print("assistant messages by provider, model and stop reason in %s" % path)
    for key, n in sorted(counts.items(), key=lambda kv: -kv[1]):
        print("%5d  %s / %s / %s" % ((n,) + key))
    print("first timestamp %s, last timestamp %s" % (first, last))
    families = {(model or "").split("-")[0] for _p, model, _s in counts}
    print("model families: %s" % ", ".join(sorted(families)))


if __name__ == "__main__":
    main(sys.argv[1])
