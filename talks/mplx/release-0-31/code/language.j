# pragma-jennifer-version: >=0.31.0
# language.j - func literals, struct field defaults, an optional options
# parameter, a callback that may be null, and for over a channel.

use channel;
use io;
use lists;
use strings;
use task;

# Retry has defaults: a literal names only what differs.
def struct Retry {
    tries as int init 3,
    pauseMs as int init 200,
    onFail as func(string) init null
};

# opts? may be left out: it is then Retry{}.
func plan(name as string, opts? as Retry) as string {
    if ($opts.onFail != null) {
        $opts.onFail($name);
    }
    return "{$name}: {$opts.tries} tries, {$opts.pauseMs} ms apart";
}

io.printf("%s\n", plan("backup"));
io.printf("%s\n", plan("upload", Retry{tries: 5}));
io.printf(
    "%s\n",
    plan(
        "report",
        Retry{pauseMs: 50, onFail: func(what as string) {
            io.printf("watching %s\n", $what);
        }}));

# atLeast returns a function that keeps its own copy of `limit`.
func atLeast(limit as int) as func(int) as bool {
    return func(n as int) as bool {
        return $n >= $limit;
    };
}

def sizes as list of int init [3, 18, 7, 42];
io.printf("%a\n", lists.filter($sizes, atLeast(10)));
io.printf(
    "%a\n",
    lists.map($sizes, func(n as int) as string {
        return strings.replicate("#", $n // 6 + 1);
    }));

# A producer task and a loop that ends when the channel is closed.
def ch as channel of int init channel.make(2);
def feeder as task of null init spawn {
    defer channel.close($ch);
    for (def i in 1..5) {
        channel.send($ch, $i * $i);
    }
};
def sum as int init 0;
for (def v in $ch) {
    $sum = $sum + $v;
}
task.wait($feeder);
io.printf("sum %d\n", $sum);
