# 0.30.0: one document tree, read from MyST and HTML, checked, numbered,
# and written back as Markdown, reST and plain text.
use io;
use json;
import "doctree.j" as doctree;
import "html.j" as html;
import "markdown.j" as markdown;
import "myst.j" as myst;
import "rst.j" as rst;

def src as string init '---
title: Field notes
authors: [mplx]
lang: en
---

```{contents}
```

(setup)=
# Setup

Energy is {math}`E = mc^2`. See {ref}`results` and [the log](#log).

(results)=
# Results

All green on <https://jennifer-lang.dev/>.
';

# Metadata from the front matter, a position on every block.
def doc as doctree.Node init myst.parse($src);
io.printf("%s by %v, lang %s\n", $doc.meta.title, $doc.meta.authors, $doc.meta.lang);
def h as doctree.Node init doctree.get($doc, "heading");
io.printf("%s at line %d\n", doctree.textOf($h), $h.line);

# Links checked inside the tree; nothing is fetched.
for (def i in doctree.checkLinks($doc)) {
    io.printf("%d:%d: %s #%s\n", $i.line, $i.col, $i.what, $i.id);
}

# What each writer would lose, before anything is written.
for (def l in doctree.losses($doc, markdown.WRITE_CAPS)) {
    io.printf("markdown loses %s: %s %s\n", $l.pointer, $l.kind, $l.what);
}
for (def l in doctree.losses($doc, rst.WRITE_CAPS)) {
    io.printf("rst loses %s: %s %s\n", $l.pointer, $l.kind, $l.what);
}

# A writer refuses a loss unless told to drop it.
def mo as markdown.WriteOptions;
try {
    markdown.write($doc, $mo);
} catch (e) {
    io.printf("%s: %s\n", $e.kind, $e.message);
}
$mo.onLoss = "drop";
io.printf("\n%s", markdown.write($doc, $mo));

# Numbered headings, a contents list and refs in plain text.
def topts as doctree.TextOptions;
$topts.onLoss = "drop";
io.printf("\n%s", doctree.renderText(doctree.number($doc, doctree.NumberOptions{}), $topts));

# HTML in: the script is left out, the rest becomes Markdown.
def page as string init '<h2>Notes</h2><script>track()</script><p>Some <em>text</em>.</p>';
def fromWeb as doctree.Node init doctree.fromHtml(html.parse($page), doctree.HtmlReadOptions{});
io.printf("\n%s", markdown.write($fromWeb, $mo));

# The JSON form says which version it needs: 1 still reads on 0.29.0.
io.printf(
    "\nversion %d and %d\n",
    json.asInt(doctree.toJson($fromWeb), "/doctree"),
    json.asInt(doctree.toJson($doc), "/doctree"));
