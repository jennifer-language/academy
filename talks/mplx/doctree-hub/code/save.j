use io;
import "rst.j" as rst;
import "doctree.j" as doctree;

# Process 1: read reStructuredText, write the tree as JSON to stdout.
def src as string init "Setup\n=====\n\nRun ``make``.\n";
io.printf("%s\n", doctree.toJson(rst.parse($src)));
