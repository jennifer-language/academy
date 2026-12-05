use io;
use heap;

def struct Job {
    priority as int,
    name as string
};

func priorityOf(j as Job) as int {
    return $j.priority;
}

def q as heap.Heap init heap.new(priorityOf);
$q = heap.push($q, Job{priority: 2, name: "tax return"});
$q = heap.push($q, Job{priority: 1, name: "fix the roof"});
$q = heap.push($q, Job{priority: 3, name: "feed the cat"});
while (heap.size($q) > 0) {
    def j as Job init heap.peek($q);
    io.printf("%d %s\n", $j.priority, $j.name);
    $q = heap.pop($q);
}
