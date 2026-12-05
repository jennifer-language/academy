use io;
use channel;
use task;

def results as channel of int init channel.make(10);
def workers as list of task of null init [];
for (def n in 1..4) {
    $workers[] = spawn {
        channel.send($results, $n * $n);
    };
}
for (def w in $workers) {
    task.wait($w);
}
io.printf("%d results waiting\n", channel.size($results));
def total as int init 0;
while (channel.size($results) > 0) {
    $total = $total + channel.recv($results);
}
io.printf("total: %d\n", $total);
