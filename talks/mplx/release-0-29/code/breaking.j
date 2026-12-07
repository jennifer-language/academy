# 0.29.0: behaviour changes a program may depend on.
use io;
use math;
use os;
use time;
import "feed.j" as feed;

# A child killed by a signal exits 128 + the signal, as in a shell (was -1).
def r as os.Result init os.run(["sh", "-c", "kill -TERM $$"]);
io.printf("killed by SIGTERM: exit %d\n", $r.exitCode);

# convert.toInt of a fractional float throws (lint: L302); say how to round.
def price as float init 2.5;
io.printf("trunc %d, round %d\n", math.trunc($price), math.round($price));

# One UTC offset range: whole minutes within 23:59.
try {
    time.fromIso("2026-12-01T12:00:00+24:00");
} catch (e) {
    io.printf("offset +24:00: %s\n", $e.kind);
}

# A module throws its own kind for malformed input, here "feed" (was "xml").
try {
    feed.parse("<rss><channel>");
} catch (e) {
    io.printf("broken feed: %s\n", $e.kind);
}
