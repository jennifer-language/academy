# 0.30.0: the symbol index of the libraries, from `jennifer doc --json`.
# Run with the jennifer on PATH, or set JENNIFER to the binary.
use io;
use json;
use os;
use strings;

def exe as string init os.getEnv("JENNIFER");
if ($exe == "") {
    $exe = "jennifer";
}
def r as os.Result init os.run([$exe, "doc", "--json"]);
def idx as json.Value init json.decode($r.stdout);
io.printf("%s: %d builtins\n", json.asString($idx, "/version"), json.length($idx, "/builtins"));

# Search the summaries, as the API site does.
for (def i in 0..json.length($idx, "/builtins")) {
    def at as string init "/builtins/{$i}";
    if (strings.contains(json.asString($idx, $at + "/summary"), "float32")) {
        io.printf("  %s\n", json.asString($idx, $at + "/signatures/0"));
    }
}

# What 0.30.0 removed, and what to use instead.
for (def i in 0..json.length($idx, "/removed")) {
    def at as string init "/removed/{$i}";
    if (json.asString($idx, $at + "/release") == "0.30.0") {
        io.printf(
            "%s -> %s\n",
            json.asString($idx, $at + "/name"),
            json.asString($idx, $at + "/instead"));
    }
}
