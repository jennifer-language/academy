use io;
use task;

def const CHUNK as int init 4;

func sumPart(part as list of int) {
    def s as int init 0;
    for (def x in $part) {
        $s = $s + $x;
    }
    return $s;
}

def data as list of int init [];
for (def n in 1..13) {
    $data[] = $n;
}
def jobs as list of task of int init [];
def start as int init 0;
while ($start < len($data)) {
    def part as list of int init $data[$start..$start + CHUNK - 1];
    $jobs[] = spawn {
        return sumPart($part);
    };
    $start = $start + CHUNK;
}
def total as int init 0;
for (def s in task.waitAll($jobs)) {
    $total = $total + $s;
}
io.printf("sum of 1..12: %d\n", $total);
