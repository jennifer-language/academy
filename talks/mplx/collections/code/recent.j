use io;
import "ringbuffer.j" as ringbuffer;

def log as ringbuffer.RingBuffer init ringbuffer.new(3);
for (def line in ["start", "load", "save", "quit"]) {
    $log = ringbuffer.push($log, $line);
}
io.printf("%v\n", ringbuffer.toList($log));
io.printf("oldest: %s, full: %t\n", ringbuffer.first($log), ringbuffer.isFull($log));
