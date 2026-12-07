# 0.29.0: declared return types, func signatures, and library functions
# as values.
use convert;
use io;
use lists;
use math;
use strings;

def struct Point {
    x as int,
    y as int
};

# The result is checked at every return, as a def is.
func parsePoint(s as string) as Point {
    def parts as list of string init strings.split($s, ",");
    return Point{x: convert.toInt($parts[0]), y: convert.toInt($parts[1])};
}

# as null: returns nothing; "return 1;" in here is a parse error.
func show(p as Point) as null {
    io.printf("(%d, %d)\n", $p.x, $p.y);
}

# Wrong on purpose: the documented type is int, one path returns a string.
func lengthOf(s as string) as int {
    if ($s == "") {
        return "empty";
    }
    return len($s);
}

func longEnough(s as string, n as int) as bool {
    return len($s) >= $n;
}

show(parsePoint("3,4"));

try {
    lengthOf("");
} catch (e) {
    io.printf("%s: %s\n", $e.kind, $e.message);
}

# A signature belongs to the binding and is checked where a function is bound.
def guard as func(string, int) as bool init longEnough;
io.printf("guard: %v\n", $guard("jennifer", 4));
try {
    $guard = parsePoint;
} catch (e) {
    io.printf("%s: %s\n", $e.kind, $e.message);
}

# Library functions are values: no wrapper function needed.
io.printf("%v\n", lists.map([1.0, 4.0, 9.0], math.sqrt));
io.printf("%v\n", lists.map(["a", "b"], strings.upper));
