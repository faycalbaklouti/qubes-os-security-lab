set -u
echo "== qubesd journal from $SINCE to $UNTIL: lines about failed starts, unretrieved exceptions and discarded preloaded disposables"
journalctl -u qubesd --since "$SINCE" --until "$UNTIL" --no-pager -o short-iso | grep -E 'Start failed|never retrieved|Discarding preloaded|falling back to normal|unhandled exception' | sed -E 's/^([0-9T:+-]+) dom0 qubesd\[[0-9]+\]: /\1 /' | cut -c1-240
echo "(end)"
