use io;
use maps;
use lists;
use strings;
import "@deckyard/docs/" as docs;
import "markdown.j" as markdown;
import "doctree.j" as doctree;

# How many nodes of each kind a tree holds.
func census(n as doctree.Node, counts as map of string to int) as map of string to int {
    if (not maps.has($counts, $n.kind)) {
        $counts[$n.kind] = 0;
    }
    $counts[$n.kind] = $counts[$n.kind] + 1;
    for (def c in $n.children) {
        $counts = census($c, $counts);
    }
    return $counts;
}

func count(m as map of string to int, kind as string) as int {
    if (maps.has($m, $kind)) {
        return $m[$kind];
    }
    return 0;
}

# The kinds of the top-level blocks, in order.
func outline(doc as doctree.Node) as string {
    def seq as list of string init [];
    for (def b in $doc.children) {
        $seq[] = $b.kind;
    }
    return strings.join($seq, " ");
}

def md as string init "# Notes\n\n> [!WARNING]\n> Back up *first*.\n\n" +
    "> Quoted *word*.\n\nRaw <u>html</u>.\n";
def tree as doctree.Node init markdown.parse($md);
def before as map of string to int init census($tree, {});
def after as map of string to map of string to int init {};
def blocks as map of string to string init {"md": outline($tree)};
for (def fmt in ["docx", "odt", "rtf"]) {
    def file as bytes init docs.write(docs.fromDoctree($tree), $fmt);
    def back as doctree.Node init docs.toDoctree(docs.read($file));
    $after[$fmt] = census($back, {});
    $blocks[$fmt] = outline($back);
}
io.printf("%s|pad=13|align=left md docx  odt  rtf\n", "kind");
def kinds as list of string init maps.keys($before);
for (def f in ["docx", "odt", "rtf"]) {
    for (def k in maps.keys($after[$f])) {
        if (not lists.contains($kinds, $k)) {
            $kinds[] = $k;
        }
    }
}
for (def k in lists.sort($kinds)) {
    def row as list of int init [count($before, $k)];
    for (def f in ["docx", "odt", "rtf"]) {
        $row[] = count($after[$f], $k);
    }
    def same as bool init $row[1] == $row[0] and $row[2] == $row[0] and $row[3] == $row[0];
    if (not $same) {
        io.printf(
            "%s|pad=13|align=left %d|pad=2 %d|pad=4 %d|pad=4 %d|pad=4\n",
            $k,
            $row[0],
            $row[1],
            $row[2],
            $row[3]);
    }
}
for (def f in ["md", "docx", "rtf"]) {
    io.printf("%s|pad=5|align=left %s\n", $f, $blocks[$f]);
}
