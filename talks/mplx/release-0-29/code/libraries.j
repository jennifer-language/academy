# 0.29.0: a heap, set helpers, grapheme clusters and IANA time zones.
use heap;
use io;
use lists;
use maps;
use strings;
use time;

def struct Job {
    name as string,
    priority as int
};

func priorityOf(j as Job) as int {
    return $j.priority;
}

# A priority queue as a value: push and pop return the new heap.
def h as heap.Heap init heap.new(priorityOf);
$h = heap.push($h, Job{name: "backup", priority: 3});
$h = heap.push($h, Job{name: "alert", priority: 1});
$h = heap.push($h, Job{name: "report", priority: 2});
while (heap.size($h) > 0) {
    def j as Job init heap.peek($h);
    io.printf("%d %s\n", $j.priority, $j.name);
    $h = heap.pop($h);
}

# Sets: lists.unique keeps first occurrences, maps.intersect common keys.
io.printf("%v\n", lists.unique(["b", "a", "b", "c", "a"]));
def admins as map of string to bool init {"ada": true, "bob": true};
def online as map of string to bool init {"bob": true, "cy": true};
io.printf("%v\n", maps.keys(maps.intersect($admins, $online)));

# What a reader sees as one character: e + combining accent, a flag.
def s as string init "é\U0001F1E6\U0001F1F9!";
io.printf("%d runes, %d graphemes\n", len($s), len(strings.graphemes($s)));

# IANA zones with daylight saving, resolved at the instant.
def t as time.Time init time.fromIso("2026-07-01T12:00:00Z");
io.printf("%s\n", time.iso(time.inZone($t, "Europe/Vienna")));
io.printf("%s\n", time.iso(time.inZone(time.fromIso("2026-12-01T12:00:00Z"), "Europe/Vienna")));
def local as time.Time init time.parseIn("2026-03-29 02:30", "%Y-%m-%d %H:%M", "Europe/Vienna");
io.printf("%s (in the gap: the offset before it)\n", time.iso($local));
