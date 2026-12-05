use io;
use lists;

def todo as list of string init ["milk", "bread"];
$todo[] = "eggs";
io.printf("first: %s, last: %s\n", $todo[0], $todo[len($todo) - 1]);
io.printf("eggs on it: %t\n", lists.contains($todo, "eggs"));
for (def item in $todo) {
    io.printf("- %s\n", $item);
}
