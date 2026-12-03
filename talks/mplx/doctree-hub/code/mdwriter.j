use io;
use strings;
use regex;
import "markdown.j" as markdown;
import "rst.j" as rst;
import "doctree.j" as doctree;

# A writer: doctree in, Markdown out, for the kinds Markdown has. Anything
# else is refused, never dropped: kind "mdwrite" names the node.
func refuse(n as doctree.Node, why as string) {
    throw Error{kind: "mdwrite", message: "cannot write a \"" + $n.kind + "\"" + $why};
}

func escape(s as string) as string {
    return regex.replace('([\\`*_\[\]<>#|!])', $s, '\$1');
}

func inlines(ns as list of doctree.Node) as string {
    def out as string init "";
    for (def c in $ns) {
        $out = $out + inline($c);
    }
    return $out;
}

func inline(n as doctree.Node) as string {
    def inner as string init inlines($n.children);
    match ($n.kind) {
        when "text" { return escape($n.text); }
        when "codespan" { return "`" + $n.text + "`"; }
        when "emphasis" { return "*" + $inner + "*"; }
        when "strong" { return "**" + $inner + "**"; }
        when "link" { return "[" + $inner + "](" + $n.url + ")"; }
        when "line_break" { return "\\\n"; }
    }
    refuse($n, "");
}

func block(n as doctree.Node) as string {
    if (len($n.attrs) > 0) {
        refuse($n, " with attrs");
    }
    match ($n.kind) {
        when "heading" { return heading($n); }
        when "paragraph" { return inlines($n.children); }
        when "code" { return "```" + $n.lang + "\n" + $n.text + "```"; }
        when "quote" { return quoted(blocks($n.children)); }
        when "admonition" { return alert($n); }
        when "list" {
            def out as list of string init [];
            for (def item in $n.children) {
                $out[] = "- " + strings.replace(blocks($item.children), "\n", "\n  ");
            }
            return strings.join($out, "\n");
        }
        when "thematic_break" { return "---"; }
    }
    refuse($n, "");
}

func heading(n as doctree.Node) as string {
    return strings.replicate("#", $n.level) + " " + inlines($n.children);
}

# An admonition as a GitHub-style alert, which markdown.parse reads back.
func alert(n as doctree.Node) as string {
    return quoted("[!" + strings.upper($n.lang) + "]\n" + blocks($n.children));
}

func quoted(s as string) as string {
    return "> " + strings.replace($s, "\n", "\n> ");
}

# Blocks separated by a blank line; a run of inline nodes (a tight item) as one.
func blocks(ns as list of doctree.Node) as string {
    def out as list of string init [];
    def run as string init "";
    for (def n in $ns) {
        if ($n.kind == "text" or $n.kind == "emphasis" or $n.kind == "strong" or
            $n.kind == "codespan" or $n.kind == "link") {
            $run = $run + inline($n);
        } else {
            $out[] = block($n);
        }
    }
    if ($run != "") {
        $out[] = $run;
    }
    return strings.join($out, "\n\n");
}

# The caller's decision, made explicit: ids and classes are not needed.
func noAttrs(n as doctree.Node) as doctree.Node {
    $n.attrs = {};
    def kids as list of doctree.Node init [];
    for (def c in $n.children) {
        $kids[] = noAttrs($c);
    }
    $n.children = $kids;
    return $n;
}

func write(doc as doctree.Node) as string {
    return blocks($doc.children) + "\n";
}

func main() {
    def md as string init "# Plan\n\nRun *make* in `src/`.\n\n" +
        "> [!NOTE]\n> Needs Go \\*1.25\\*.\n";
    def tree as doctree.Node init markdown.parse($md);
    def out as string init write($tree);
    io.printf("%s", $out);
    io.printf("md -> tree -> md -> tree, equal: %v\n", markdown.parse($out) == $tree);
    def plan as doctree.Node init rst.parse("Plan\n====\n\nRun *make*.\n");
    for (def t in [$plan, noAttrs($plan), rst.parse(".. topic:: Aside\n\n   Text.\n")]) {
        try {
            io.printf("%s", write($t));
        } catch (e) {
            io.printf("%s: %s\n", $e.kind, $e.message);
        }
    }
}

main();
