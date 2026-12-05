---
theme: ivy
ratio: 16:9
transition: fade
---

# A basic introduction to doctree

![Jennifer](jennifer-logo.png)

A document as a tree of nodes: read it from Markdown, look inside, change
it, and write it out as HTML, terminal text, PDF or JSON.

December 2026, by [@mplx](https://github.com/mplx).\
Based on **Jennifer 0.29.0**

<!-- notes:
This talk is for people who can write small Jennifer programs with variables,
functions, lists, maps and structs, and who have never treated a document as
data. doctree is a module that ships with Jennifer. By the end you can parse a
Markdown file, find and change things in it, and render it in four formats.
Every program is in the talk's code folder, and every output on the slides is
what it printed.
-->

---

## A document is a tree

```text
Markdown text                                     HTML
reST text      -- parse -->  tree  -- render -->  terminal text
MyST text                     |                   PDF
                      JSON: save, load
```

- **Content** (a heading, a list, a link) lives in the tree
- **Format** (HTML tags, terminal colours, PDF pages) is chosen at the end
- Markdown, reStructuredText and MyST all parse into the same tree

<!-- notes:
Text in a file is just characters. A program that wants to know "which
headings does this document have" or "where do its links point" would have to
re-read the Markdown rules every time. A parser does that once and hands back a
tree: the document is the root, its blocks are children, and the words inside
them are children of those. The renderers then turn the same tree into HTML for
a browser, styled text for a terminal or pages of a PDF. Separating the content
from the format is the whole idea.
-->

---

## One struct for every node

```jennifer excerpt
export def struct Node {          # in modules/doctree.j
    kind as string,               # "heading", "paragraph", "text", ...
    level as int,                 # a heading's level, 1 to 6
    text as string,               # the words of a "text" node
    lang as string,               # a code block's language
    ordered as bool,              # a numbered list?
    url as string,                # where a link or image points
    title as string,
    align as string,              # a table cell's alignment
    attrs as map of string to string,   # id, class, ...
    children as list of Node      # the nodes inside this one
};
```

<!-- notes:
There is no separate struct for a heading and another for a link. Every node
is a doctree.Node, and its kind string says what it is. Each kind uses only the
fields it needs: a heading uses level, a text node uses text, a link uses url,
and the rest stay at their zero value. children is what makes it a tree: a
list of more nodes of the same struct. Block kinds include document, heading,
paragraph, list, item, table and code; inline kinds include text, strong,
emphasis, codespan and link.
-->

---

## A first tree

`markdown.parse("# Shopping\n\n- milk\n- **fresh** bread\n")` gives:

```text
document
  heading
    text "Shopping"
  list
    item
      text "milk"
    item
      strong
        text "fresh"
      text " bread"
```

<!-- notes:
This is the tree that markdown.parse built from a heading and a two-item
list, printed with one node per line and two spaces of indent per level. The
document root has two children, one per block. The heading's words sit in a
text node below it. The second item is split into two pieces, because the bold
word is its own strong node with a text inside. Bold, italics, a link or a
code span always add a level like that.
-->

---

## Walking the children

```jennifer excerpt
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

show(markdown.parse($md), "");
```

<!-- notes:
This is the program that printed the previous slide, first.j in the code
folder, without its imports: markdown reads the text, doctree knows the tree.
show prints a node, then calls itself for each child with a deeper indent. A
function that calls itself for every child is called recursion, and it is the
normal way to visit a whole tree, because you do not know in advance how deep
it goes.
-->

---

## Reading a node

| Call | Gives | Example |
| --- | --- | --- |
| `doctree.typeOf(n)` | the kind | `"heading"` |
| `doctree.children(n)` | the direct children | a `list of Node` |
| `doctree.text(n)` | all the words below `n`, joined | `"fresh bread"` |
| `doctree.level(n)` | a heading's level, else 0 | `2` |
| `doctree.attr(n, "href")` | a link's target; also `"lang"`, `"id"`, ... | `"https://..."` |

The fields work too: `$n.kind`, `$n.level`, `$n.url`.

<!-- notes:
These five accessors are the reading vocabulary. text is the one you will use
most: on a text node it gives its words, on any other node it collects every
word below it, so the text of the second item is "fresh bread" without the
bold markers. attr reads named values: href for a link, lang for a code block,
and anything in attrs, such as an id. Reading the struct fields directly is
just as fine; the accessors read the same way as the xml and html modules.
-->

---

## Finding nodes with selectors

```jennifer excerpt
for (def h in doctree.findAll($doc, "heading")) {
    io.printf("h%d %s\n", doctree.level($h), doctree.text($h));
}
io.printf("%s\n", doctree.text(doctree.get($doc, "list/item[2]")));
def a as doctree.Node init doctree.get($doc, "paragraph/link");
io.printf("%s -> %s\n", doctree.text($a), doctree.attr($a, "href"));
```

```text
h1 Shopping
h2 Dairy
eggs
the shop -> https://shop.example
```

<!-- notes:
The document here has two headings, a list of milk and eggs, and a paragraph
with a link to the shop. A selector is a path of kinds separated by slashes,
like a file path. findAll returns every match, get only the first.
list/item[2] means the second item of a list; counting starts at 1. A star
matches any kind. The program is find.j in the code folder.
-->

---

## Selectors look one level down

```jennifer excerpt
io.printf("%v\n", doctree.has($doc, "paragraph/link"));
io.printf("%v\n", doctree.has($doc, "link"));
io.printf("[%s]\n", doctree.typeOf(doctree.get($doc, "table")));
```

```text
true
false
[]
```

- Each step matches **direct children** only
- No match: `get` returns a node whose kind is `""`

<!-- notes:
has says whether anything matches. The same document has a link, yet "link"
finds nothing: each step of a selector looks only at the children of the
nodes found so far, and the link sits inside a paragraph, not directly below
the document. A selector is a precise address, not a search. When nothing
matches, get does not fail; it returns an empty node, so check with has first
when a node might be missing.
-->

---

## Finding nodes anywhere

```jennifer excerpt
func links(n as doctree.Node) as list of doctree.Node {
    def found as list of doctree.Node init [];
    if ($n.kind == "link") {
        $found[] = $n;
    }
    for (def c in $n.children) {
        $found = lists.concat($found, links($c));
    }
    return $found;
}
```

```text
the manual: https://docs.jennifer-lang.dev/
academy: https://academy.jennifer-lang.dev/
the forge: https://git.jennifer-lang.dev/
```

<!-- notes:
To find nodes wherever they are, walk the tree yourself, the way show did:
check the node, then ask every child and collect what they found. links.j runs
this on a paragraph and a list. One link is in the paragraph, one in a list
item, and the last one is inside bold text in a list item, three levels down.
Use a selector when you know where a node sits, and a walk when you do not.
-->

---

## Building a tree by hand

```jennifer excerpt
func txt(s as string) as doctree.Node {
    return doctree.Node{kind: "text", text: $s};
}

def h1 as doctree.Node init doctree.Node{kind: "heading", level: 1};
$h1.children[] = txt("Hello");
def p as doctree.Node init doctree.Node{kind: "paragraph"};
$p.children[] = txt("Built by hand.");
def doc as doctree.Node init doctree.Node{kind: "document"};
$doc.children = [$h1, $p];
io.printf("%s\n", doctree.render("html", $doc));
```

```text
<h1>Hello</h1><p>Built by hand.</p>
```

<!-- notes:
A parser is only one way to get a tree. A program can write the struct
literals itself: a report generator builds headings and tables from its data
and never writes Markdown. Because doctree ships with Jennifer, a literal may
name only the fields it uses; the others start empty. Appending with the empty
brackets adds a child, and a list of nodes can be assigned at once. Words always go in text nodes: a heading or a
paragraph holds them as children, not in its own text field.
-->

---

## Changing a tree: return a new one

```jennifer excerpt
# Every heading one level smaller, in a copy.
func demote(n as doctree.Node) as doctree.Node {
    if ($n.kind == "heading" and $n.level < 6) {
        $n.level = $n.level + 1;
    }
    for (def i in 0..len($n.children)) {
        $n.children[$i] = demote($n.children[$i]);
    }
    return $n;
}
```

```text
<h1>Notes</h1><h2>Monday</h2><p>Text.</p>
<h2>Notes</h2><h3>Monday</h3><p>Text.</p>
```

<!-- notes:
Jennifer copies structs and lists on assignment and when they are passed to a
function. So demote gets its own copy of the node, changes it, replaces each
child with a changed copy, and returns the result. The caller's tree stays
as it was: the first output line is the original, the second the demoted
copy. That is handy for including one document in another, where its h1
should become an h2. Take a node, return a new one: the pattern works for
every change.
-->

---

## Adding a table of contents

```jennifer excerpt
func withContents(doc as doctree.Node) as doctree.Node {
    def toc as doctree.Node init doctree.Node{kind: "list"};
    for (def h in doctree.findAll($doc, "heading")) {
        if ($h.level == 2) {
            def item as doctree.Node init doctree.Node{kind: "item"};
            $item.children[] = txt(doctree.text($h));
            $toc.children[] = $item;
        }
    }
    def rest as list of doctree.Node init $doc.children[1..];
    $doc.children = lists.concat([$doc.children[0], $toc], $rest);
    return $doc;
}
```

<!-- notes:
Here the change is an addition. findAll collects the top-level headings, and
each level-2 heading becomes an item of a new list. The new children are the
first block, the title, then the list, then everything after the title. toc.j
renders a short trip plan for the terminal: Trip, then a list of Packing and
Route, then the two sections themselves. txt is the helper from the slide
before. To make the entries clickable,
give each heading an id and use link nodes; the advanced doctree talk shows
how.
-->

---

## One tree, three outputs

```jennifer excerpt
def md as string init "# Hello\n\nSome *styled* `code` text.\n";
def doc as doctree.Node init markdown.parse($md);
io.printf("%s\n", doctree.render("html", $doc));
io.printf("%s\n", doctree.render("ansi", $doc));
def opts as doctree.PdfOptions init doctree.pdfDefaults();
fs.writeBytes("hello.pdf", doctree.renderPdf($doc, $opts));
```

```text
<h1>Hello</h1><p>Some <em>styled</em> <code>code</code> text.</p>
Hello

Some styled code text.
```

<!-- notes:
render takes a format name and a tree and returns a string: "html" for a web
page, "ansi" for a terminal. On a real terminal the heading is bold, styled
italic and code cyan; piped into a file, as here, the styling switches itself
off, and NO_COLOR does the same. A PDF is bytes, not a string, so renderPdf
has its own function and takes options. render.j writes hello.pdf into the
current directory, so run it where a new file does no harm.
-->

---

## PDF options

```jennifer excerpt
def opts as doctree.PdfOptions init doctree.pdfDefaults();
$opts.pageWidth = 595;                    # A4 instead of US Letter
$opts.pageHeight = 842;
$opts.bodySize = 12;                      # points
$opts.title = "Making tea";               # shown in the viewer
$opts.bookmarkLevel = 2;                  # h1 and h2 in the sidebar
$opts.tableHeaderFill = doctree.gray(230);
```

- Start from `pdfDefaults()`, change only what you need
- Sizes are in points: 72 to the inch
- An `h1` always starts a new page; `doctree.pageBreak()` forces one

<!-- notes:
PdfOptions has many fields, so you never write one from scratch. pdfDefaults
returns a complete set: US Letter paper, 54-point margins, Helvetica at 11
points. Copy it and change what you care about. title fills the document
properties, bookmarkLevel adds a clickable outline, and gray or rgb shade the
table headers. The standard PDF fonts cover Western European text only; the
module page explains how to embed a TrueType font for other scripts.
-->

---

## Saving and loading: JSON

```jennifer excerpt
def doc as doctree.Node init markdown.parse("# Hi\n\nText.\n");
fs.writeString("doc.json", json.encode(doctree.toJson($doc)));
def saved as string init fs.readString("doc.json");
def back as doctree.Node init doctree.fromJson(json.decode($saved));
io.printf("same tree: %v\n", $back == $doc);
io.printf("%s\n", $saved);
```

```text
same tree: true
{"doctree":1,"root":{"kind":"document","children":[
{"kind":"heading","level":1,"children":[{"kind":"text","text":"Hi"}]},
{"kind":"paragraph","children":[{"kind":"text","text":"Text."}]}]}}
```

<!-- notes:
toJson turns a tree into a JSON value, and json.encode makes that one line of
text, which save.j writes to doc.json and prints; the slide breaks that line in
three. json.decode and fromJson read it back, and the two trees compare equal. Why not save Markdown instead? A changed or hand-built
tree can hold things Markdown cannot say, such as ids on any node, page breaks
or table cells that span columns. JSON keeps every field. Use it to cache a
parsed document or to hand a tree to another program.
-->

---

## One Markdown file, three outputs

```jennifer excerpt
def src as string init os.ARGS[1];
def name as string init path.stem($src);
def doc as doctree.Node init markdown.parse(fs.readString($src));
fs.writeString($name + ".html", doctree.render("html", $doc));
def opts as doctree.PdfOptions init doctree.pdfDefaults();
$opts.title = doctree.text(doctree.get($doc, "heading"));
$opts.bookmarkLevel = 2;
fs.writeBytes($name + ".pdf", doctree.renderPdf($doc, $opts));
io.printf("%s\n", doctree.render("ansi", $doc));
```

`jennifer run convert.j guide.md` writes `guide.html` and `guide.pdf` and
prints the terminal version.

<!-- notes:
Everything so far in one small tool, convert.j, shown without its imports and
its usage check. The file is parsed once; every output is a different walk
over the same tree. The PDF's title comes from the tree itself: the text of
the first heading. guide.md, a short tea recipe with a table, a numbered list
and a tip, is in the code folder, and the output files land in the directory
you run it from.
-->

---

## The result

![The first page of guide.pdf](guide-pdf.png)

<!-- notes:
This is the top of the first page of guide.pdf. The table kept its
right-aligned column, the numbered list its numbers, the bold words their
weight, and the tip became an indented block with a heading. The link to the
academy is plain text on paper; in the HTML it is a link, and the terminal
version prints the address in parentheses after the word. Same tree, three
results, each suited to where it is read.
-->

---

## Errors you will meet

```text
still h1
[doctree] bad selector step "item[0]" (want name or name[k], k from 1)
[doctree] doctree: a heading's level must be 1-6, got 7
[doctree] doctree JSON: /root/children/0: a "list" node cannot hold a "paragraph"
[limit] doctree: tree nests deeper than 200 nodes
```

| Kind | Means |
| --- | --- |
| `"doctree"` | a bad selector, a node that breaks the rules, malformed JSON |
| `"limit"` | a tree too deep (200) or too big (500,000 nodes) |

<!-- notes:
mistakes.j provokes each of these and prints the error's kind in brackets.
Selector indexes start at 1, so item[0] is an error, not an empty result.
A heading level outside 1 to 6 is refused when rendering. fromJson is strict:
it checks every node, refuses a paragraph directly in a list, and names the
place with a JSON pointer. The limit kind protects against trees so large or
deep that they would exhaust memory or the stack. Catch by kind, never by the
message text.
-->

---

## Common mistakes

- **Changing a copy.** A node from `get` is a copy: `$h.level = 2;`
  leaves `$doc` alone (the "still h1" line)
- **Expecting a deep search.** Selectors match direct children; walk the tree
  to find nodes anywhere
- **Words in the wrong place.** A heading's text is a `text` child, not its
  `text` field
- **Not checking `get`.** No match gives a node of kind `""`; use `has` first
- **Expecting raw HTML.** HTML in Markdown is escaped; `renderHtml` with
  `allowRawHtml` passes it through, for trusted input only

<!-- notes:
The first one catches everyone once. get returns a copy of the node, so
changing it leaves the tree alone; to change the tree, build a new one as
demote did. The second explains most "my selector finds nothing" questions.
The third shows up when building trees by hand: an empty heading renders
because its words are in the wrong field. The last one is deliberate: a README
or comment from a stranger cannot slip a script into your page.
-->

---

## Where to go next

- The module reference: [doctree](https://docs.jennifer-lang.dev/modules/doctree.html)
  and [markdown](https://docs.jennifer-lang.dev/modules/markdown.html)
- Writing the input: [Introduction to Markdown](https://academy.jennifer-lang.dev/talks/mplx/markdown/)
- Under the hood: [Inside a document pipeline](https://academy.jennifer-lang.dev/talks/mplx/doctree/)
  (selectors, transforms, reST and MyST, fonts)
- The design: [One tree between formats](https://academy.jennifer-lang.dev/talks/mplx/doctree-hub/)
  (validation, the JSON form, writing your own readers and writers)
- Every program from these slides: the talk's `code/` folder

<!-- notes:
The module pages list every function and option this talk left out: XHTML,
images in PDFs, embedded fonts, running footers. The Markdown talk covers what
you can write in the input. The advanced doctree talk goes inside the
pipeline: the other readers, numbered figures, links in a table of contents,
fonts and hostile input. One tree between formats explains why the tree is
shaped as it is, what a conversion loses, and how to add a format of your
own. The code folder has every program with a README that says how to run it.
-->
