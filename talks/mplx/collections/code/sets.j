use io;
use lists;
use maps;

def tags as list of string init lists.unique(["go", "j", "go", "lua"]);
def mine as map of string to bool init {"j": true, "go": true};
def yours as map of string to bool init {"j": true, "rust": true};
io.printf("%v\n", $tags);
io.printf("both: %v\n", maps.keys(maps.intersect($mine, $yours)));
io.printf("either: %v\n", maps.keys(maps.merge($mine, $yours)));
