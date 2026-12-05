use io;
use maps;

def stock as map of string to int init {"apples": 3, "pears": 0};
$stock["plums"] = 12;
io.printf("plums: %d\n", $stock["plums"]);
if (not maps.has($stock, "kiwis")) {
    io.printf("no kiwis\n");
}
for (def fruit in $stock) {
    io.printf("%s %d\n", $fruit, $stock[$fruit]);
}
