use io;
import "markdown.j" as markdown;
import "doctree.j" as doctree;

def md as string init "# Shopping\n\n- milk\n- **fresh** bread\n";
def doc as doctree.Node init markdown.parse($md);

# Print one node per line, indented by its depth.
func show(n as doctree.Node, indent as string) {
    def line as string init $indent + $n.kind;
    if ($n.kind == "text") {
        $line = $line + " \"" + $n.text + "\"";
    }
    io.printf("%s\n", $line);
    for (def c in doctree.children($n)) {
        show($c, $indent + "  ");
    }
}

show($doc, "");
