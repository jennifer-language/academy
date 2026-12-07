use io;

func warmest(temps as list of int) {
    def best as int init 0;
    for (def i in 1..len($temps) - 1) {
        if ($temps[$i] > $temps[$best]) {
            $best = $i;
        }
    }
    return $best;
}

def week as list of int init [12, 15, 14, 18, 16, 17, 21];
def day as int init warmest($week);
io.printf("warmest: day %d, %d degrees\n", $day + 1, $week[$day]);
