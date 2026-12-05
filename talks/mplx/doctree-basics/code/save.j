use io;
use fs;
use json;
import "markdown.j" as markdown;
import "doctree.j" as doctree;

def doc as doctree.Node init markdown.parse("# Hi\n\nText.\n");
fs.writeString("doc.json", json.encode(doctree.toJson($doc)));
def saved as string init fs.readString("doc.json");
def back as doctree.Node init doctree.fromJson(json.decode($saved));
io.printf("same tree: %v\n", $back == $doc);
io.printf("%s\n", $saved);
