use io;
import "doctree.j" as doctree;

# Process 2: read the JSON from stdin, check it, write it somewhere else.
def line as string init io.readLine();
def tree as doctree.Node init doctree.fromJson($line);
io.printf("same text again: %v\n", doctree.toJson($tree) == $line);
io.printf("%s\n", doctree.render("xhtml", $tree));
