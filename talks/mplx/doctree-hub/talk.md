---
theme: nordic
ratio: 16:9
transition: slide
---

# One tree between formats

![Jennifer](jennifer-logo.png)

doctree as a conversion hub: the node model, its contract, its JSON form,
what a conversion loses, and how to plug in your own readers and writers.

December 2026, by [@mplx](https://github.com/mplx).\
Based on **Jennifer 0.29.0**

<!-- notes:
This is the architecture talk about doctree: not how one format is parsed, but
why every document tool in Jennifer shares one format-neutral tree, what that
tree may hold, and what that means for converting between formats. It is for
people who write converters, document pipelines or decks that read and write
documents. The pipeline internals (selectors, PDF layout, fonts, profiling) are
in the earlier talk "Inside a document pipeline". Every output on these slides
comes from the programs in the code folder, run against the 0.29.0 modules.
-->

---

## N x M converters, or N + M

```text
markdown.parse \                      / render: html, ansi
myst.parse      \                    /  renderPdf
rst.parse        >   doctree.Node --<   toJson
fromJson        /     transforms     \  docs.fromDoctree
docs.toDoctree /                      \ your writer
```

| | Pieces | Converters you get |
| --- | --- | --- |
| Direct converters | 7 x 8 = 56 | 56 |
| A tree in the middle | 7 + 8 = 15 | 56, and every transform works for all |

<!-- notes:
Counting formats, not functions: seven sources (Markdown, MyST, rST, JSON,
DOCX, ODT, RTF) and eight targets (HTML, XHTML, ANSI, PDF, JSON, DOCX, ODT,
RTF). Direct converters would mean fifty-six programs, each with its own bugs and its own idea of what a heading is. With a
pivot tree, each format needs one reader or one writer, and the pairs come for
free. The bigger win is in the middle: a transform such as numbering figures,
checking links or dropping raw HTML is written once against the tree and works
for every pair. The price is that the tree must be able to say what the
formats say, and whatever it cannot say is lost on the way through.
-->

---

## A converter is a read and a write

```jennifer excerpt
func read(fmt as string, src as string) as doctree.Node {
    match ($fmt) {
        when "md" { return markdown.parse($src); }
        when "rst" { return rst.parse($src); }
        when "myst" { return myst.parse($src); }
        when "json" { return doctree.fromJson(json.decode($src)); }
    }
    throw Error{kind: "value", message: "no reader: " + $fmt};
}
# write($fmt, $tree): the same match over render and json.encode(toJson)
```

```text
md == myst: true, md == rst: false
rst heading attrs: {"id": "setup", "class": "title"}
```

<!-- notes:
hub.j has a read and a write function, each a match on the format name, and
a converter is write of read. It reads the same short document, a heading, a sentence and a note, from
Markdown, MyST and reStructuredText. The Markdown and MyST trees are equal under
the == operator, because the tree has no idea which syntax it came from. The
rST tree differs only in attributes: the rST reader gives every section a slug
id and marks a lone top heading as the title. That is the pattern to expect:
the shape is shared, and what is particular to a reader lands in attrs. The slide shows the first two lines of the output; the program
goes on to write a PDF and to send the rST tree through JSON to the terminal.
-->

---

## One struct for every kind

| Field | Used by |
| --- | --- |
| `kind` | every node: one of 44 names |
| `level` | `heading`, 1 to 6 |
| `text` | `text`, `codespan`, `code`, raw HTML; an `image`'s alt |
| `lang` | a `code` block's language; an `admonition`'s kind |
| `ordered` | `list` |
| `url` | `link`, `image`, a footnote reference's `#id` |
| `title` | link and image title, `topic` title, table caption, `abbr` expansion |
| `align` | `cell`: `left`, `right`, `center`, `none` or empty |
| `attrs` | everything else, as strings |
| `children` | the content, by the kind's content model |

<!-- notes:
Node is one struct, not a sum type with a variant per kind. Every reader and
writer agrees on one type, a hand-built node names only the fields it uses
(doctree ships with Jennifer, so a literal may leave fields out), and the JSON
form maps field for field. The cost is visible in this table: fields are shared
across kinds, lang means two different things, and nothing in the type says a
list has no level. The sheets deck made the other choice for cell values, an
enum read with match. For a tree of 44 kinds, the rules moved into a runtime
contract instead.
-->

---

## Block, inline, placed: a content model per kind

| Model | May hold | Kinds |
| --- | --- | --- |
| none | nothing | `text`, `codespan`, `code`, `image`, `line_break`, raw HTML, breaks, references |
| inline | inline kinds | `heading`, `paragraph`, `caption`, `line`, `strong`, `link`, `span`, ... |
| block | blocks only | `document`, `quote`, `admonition`, `topic` |
| flow | blocks and inline | `item`, `cell`, `def_desc`, `footnote`, `citation`, `container`, `legend` |
| named | the kinds listed | `list`: `item`; `table`: `row`; `row`: `cell`; ... |

**Placed** kinds (`item`, `row`, `cell`, `caption`, ...) live only in their
parent; `document` only at the root.

<!-- notes:
Each kind has a class, block, inline or placed, and a content model saying what
its children may be. The table is KIND_MODEL from doctree.j, condensed. In
0.29.0 document, quote, admonition and topic hold blocks only: the terminal and
PDF renderers lay out such a container block by block, so a loose run of text
directly inside a quote had no defined layout. Flow containers keep inline
children because a tight list item or a table cell is just text. A figure
holds flow content plus its caption and legend.
-->

---

## Fields for what every writer needs, attrs for the rest

```jennifer excerpt
# modules/doctree.j
def const KNOWN_ATTRS as map of string to string init {
    "list start": '^[0-9]{1,9}$',
    "list enumtype": '^[1aAiI]$',
    "table headerRows": '^[0-9]{1,9}$',
    "cell colspan": '^([1-9][0-9]{0,2}|1000)$',
    "item task": '^(true|false)$',
    ...
};
```

- Any other key passes: `id`, `class`, `info`, a footnote's `label`, yours
- An `align` attribute must be `left`, `right`, `center` or `justify`
- HTML writes only allow-listed attribute names; others stay in the tree

<!-- notes:
A field exists when nearly every writer must understand it: a heading level, a
cell alignment, whether a list is ordered. Everything else is a string in
attrs, the extension point: a reader can keep what it knows, and a writer that
does not care ignores it. Attributes a renderer reads as numbers or flags are
validated by pattern, so a start of "x" or a colspan of a million is refused
instead of guessed at. An align attribute is checked because XHTML writes it
into a style attribute, where free text would become CSS. colspan's twin
rowspan is in the table too.
-->

---

## The contract, checked

Five hand-built trees through `doctree.toJson`: a `list` holding a
`paragraph`, text right in the `document`, a level 7 heading, a list
`start` of `"x"`, an unknown kind `callout`.

```text
doctree JSON: /root/children/0/children/0: a "list" node cannot hold a "paragraph"
doctree JSON: /root/children/0: a "document" node cannot hold a "text"
doctree JSON: /root/children/0: a heading's level must be 1-6, got 7
doctree JSON: /root/children/0/attrs/start: must be a number of 1-9 digits, got "x"
doctree JSON: /root/children/0: unknown kind "callout"
```

<!-- notes:
contract.j builds five trees by hand, each breaking one rule, and hands them to
toJson, which checks a tree before it writes it. Each refusal is kind doctree,
so the program prints only the message, and the message names the node by its JSON Pointer, so in a tree of thousands of nodes you
know which child is wrong. The kind list is closed: callout is not a kind, and
inventing one is an error rather than a node every writer would have to guess
about. Kinds of your own go into a container or span with a class.
-->

---

## Renderers trust the tree

```text
--- the HTML renderer on the same trees
[<ul><li>x</li></ul>]
[loose]
doctree: doctree: a heading's level must be 1-6, got 7
[<ul></ul>]
[y]
```

- `render` / `renderPdf` check caps and heading levels, not shapes
- After a transform or a hand-built tree: run the contract yourself

```jennifer excerpt
doctree.toJson($tree);   # throws "doctree" or "limit"
```

<!-- notes:
The same five trees through render html. Only the heading of level 7 fails,
because HTML has no h7. The paragraph inside a list becomes a list item, the
loose text is printed, the bad start is dropped, and the unknown callout
renders as its text. Renderers walk whatever they are given, cheaply. That is a
deliberate split: readers produce valid trees and the JSON form enforces the
contract, so the renderers do not pay for a full check on every call. There is
no separate validate function in 0.29.0; toJson is it.
-->

---

## Two kinds of no, and the caps

| Check | Where | Kind |
| --- | --- | --- |
| deeper than 200 nodes, more than 500,000 nodes | `toJson`, `fromJson`, every renderer | `"limit"` |
| JSON past `json.decode`'s caps: 2,097,152 values, 1000 levels | `toJson`, `fromJson` | `"limit"` |
| the same on `jennifer-tiny`: 262,144 values, 64 levels (32 nodes deep) | both | `"limit"` |
| ANSI and PDF table grid past 50,000 empty cells | `render("ansi")`, PDF | `"limit"` |
| PDF text column under 72 pt, cell under 12 pt, row taller than a page | PDF | `"limit"` |
| unknown kind or member, bad child, level, align, attribute | `toJson`, `fromJson` | `"doctree"` |

<!-- notes:
Malformed input and too much input are different answers. A tree that breaks a
rule is kind doctree, the module's own kind; a tree that is well formed but
past a fixed cap is the generic kind limit, which every library in Jennifer
uses for a reached size, count or depth. toJson also checks its output against
the caps json.decode applies on the same binary, so whatever toJson writes,
fromJson on that binary reads back. The TinyGo build has much lower caps:
there a tree nests at most 32 nodes in JSON.
-->

---

## Strict in practice: answer each kind

```jennifer excerpt
} catch (e) {   # around doctree.fromJson(json.decode($s))
    if ($e.kind == "limit") { return "413 " + $e.message; }
    if ($e.kind == "doctree" or $e.kind == "json") { return "422 " + $e.message; }
    throw $e;
}
```

```text
ok, hi
413 doctree: tree nests deeper than 200 nodes
422 doctree JSON: /root: unknown member "color"
422 doctree JSON: /doctree: format version must be 1
422 json.decode: unterminated object at line 1, column 39
```

<!-- notes:
strict.j is the shape of a service that accepts trees from other programs: its
load function reads a tree with fromJson and, on success, returns its text. It
matches the error kind, never the message, and gives each kind its own answer;
anything else is rethrown. The inputs are a valid paragraph, 205 nested quotes,
a node with a member Node does not have, a future format version and truncated
JSON. Broken JSON is kind json: json.decode refuses it before fromJson sees a
tree, so the service answers both kinds 422. There is no lenient mode that would accept the unknown member
and drop it; a typo in a producer surfaces at once.
-->

---

## The JSON form

```text
{"doctree":1,"root":{"kind":"document","children":[{"kind":"headin
g","level":1,"attrs":{"class":"title","id":"setup"},"children":[{"
kind":"text","text":"Setup"}]},{"kind":"paragraph","children":[{"k
ind":"text","text":"Run "},{"kind":"codespan","text":"make"},{"kin
d":"text","text":"."}]}]}}
```

- Versioned: `"doctree": 1`; any other version is refused
- Canonical: zero fields left out, `attrs` keys sorted, no whitespace
- Same tree, same text: diff it, hash it, cache it
- Keeps what Markdown cannot: attributes, page breaks, spans, numbering

<!-- notes:
This is save.j's output for a two-line rST document, one line wrapped here.
Each node is an object with its kind and only the fields it sets, under the
field names, so the format is the Node struct and nothing more. Because the
output is canonical, the same tree always gives the same bytes: a build can
cache parsed documents by hash, and a test can compare trees as text. The
version number protects readers: fromJson refuses any other version, so a
later change to Node cannot be misread as version 1.
-->

---

## Between processes

```text
$ jennifer run save.j | jennifer run load.j
same text again: true
<h1 id="setup" class="title">Setup</h1><p>Run <code>make</code>.</p>
$ jennifer run save.j | jq -c '[.. | .kind? // empty]'
["document","heading","text","paragraph","text","codespan","text"]
```

```jennifer excerpt
def line as string init io.readLine();
def tree as doctree.Node init doctree.fromJson(json.decode($line));   # checked here
io.printf("same text again: %v\n", json.encode(doctree.toJson($tree)) == $line);
```

<!-- notes:
save.j parses reStructuredText and prints the tree; load.j reads it from stdin,
checks it, confirms that writing it again gives the same line, and renders
XHTML. The second process never sees rST. That is the interchange use: a parse
step and a render step in different programs, a cache between builds, or a tool
in another language reading the tree with an ordinary JSON parser, as jq does
here. Source text stays the format people edit; the JSON is the format tools
exchange.
-->

---

## What a round trip guarantees

| Trip | Guarantee in 0.29.0 |
| --- | --- |
| tree, `toJson`, `fromJson` | an equal tree (`==`), and the same JSON text again |
| Markdown, tree, a Markdown writer, tree | equal only if the writer covers every node it meets |
| Markdown, tree, DOCX, tree | not equal: both directions lose something |
| any reader, tree, HTML | one way: there is no HTML reader yet |
| source text, tree, source text | never byte for byte (`*` or `_`, `#` or underline) |

Define a round trip on trees, not on text: `parse(write(t)) == t`.

<!-- notes:
Only the JSON trip is lossless by construction. Every other trip goes through a
format that has its own vocabulary. Comparing source text is the wrong test:
Markdown has two heading styles and two emphasis markers, and the tree keeps
neither choice. Compare trees instead. Even that can fail on details that do
not matter: an rST substitution leaves three adjacent text nodes where Markdown
would make one, so two equal-looking documents differ under ==. A normal form
that joins such runs is planned, not there yet.
-->

---

## Loss has two directions

| Direction | Examples |
| --- | --- |
| The source has it, the tree does not | DOCX underline, comments, tracked deletions; maths (MyST marks it as code with class `math`); front matter and docinfo, returned beside the tree |
| The tree has it, the target does not | DOCX, ODT, RTF: an `admonition` becomes a quote with a bold title, raw HTML plain text; ANSI: an image as `[image] alt (url)`; HTML: `page_break` ignored |
| Neither keeps it | fonts, page geometry, spacing: never in the tree |

Ask both questions for every pair before you promise a conversion.

<!-- notes:
Loss enters twice. On the way in, a reader can only keep what the tree has a
kind or field for: the docs deck reads underline, comments and tracked changes,
and has nowhere to put them. On the way out, a writer can only write what the
target can express. The third row is a design choice: the tree is a document
model, not a layout model, so page geometry and fonts belong to the renderer's
options. The examples are checked against 0.29.0 and the docs deck; your own
formats need the same two questions.
-->

---

## Measure the loss

```text
kind          md docx  odt  rtf
admonition     1    0    0    0
emphasis       2    2    2    0
html_inline    2    0    0    0
paragraph      3    4    4    4
strong         0    1    1    1
text          10    9    9    5
md    heading admonition quote paragraph
docx  heading quote paragraph
rtf   heading quote paragraph
```

<!-- notes:
loss.j sends a Markdown document with a warning, a quote and inline HTML through
the docs deck to DOCX, ODT and RTF and back, counts each kind and prints the
kinds that changed. The admonition became a quote with a bold title paragraph,
which the strong line shows. The census alone misses the worst change: the
quote count stayed at one, because the converted warning and the real quote,
now both quote paragraphs, merged into one. The outline lines catch it. In RTF
the Quote style is italic, so emphasis inside a quote does not come back.
-->

---

## Decide the loss: transform between read and write

```jennifer excerpt
func rewrite(n as doctree.Node,
    step as func(doctree.Node) as list of doctree.Node)
    as list of doctree.Node {
    def kids as list of doctree.Node init [];
    for (def c in $n.children) {
        for (def k in rewrite($c, $step)) { $kids[] = $k; }
    }
    $n.children = $kids;
    return $step($n);       # [] drops, [n] keeps, more splices
}
```

```text
<h1>Notes</h1><p>Raw html.</p><h6>Fine print</h6>
doctree: doctree JSON: /root/children/2: a heading's level must be 1-6, got 7
```

<!-- notes:
Rather than letting each writer drop things in its own way, lower the tree
before writing, so the loss is a line in your program. rewrite.j rebuilds the
tree bottom up and calls a step function, passed as a function value, on each
node. dropRaw removes raw HTML; the output shows the tags gone and their text
kept. demote shifts every heading one level down for embedding in a bigger
book, and has a bug: a level 6 heading becomes 7. The contract check after the
transform catches it before any writer sees the tree. The signature is wrapped
here; the file has it on one line.
-->

---

## Write a reader: a sheet becomes a table

```jennifer excerpt
# the body of sheetTable(s as sheet.Sheet) as doctree.Node
def vals as list of list of sheet.Value init sheet.rows($s);
def shown as list of list of string init sheet.displayRows($s);
def table as doctree.Node init node("table");
$table.attrs["headerRows"] = "1";
for (def r in 0..len($shown)) {
    def row as doctree.Node init node("row");
    for (def c in 0..len($shown[$r])) {
        $row.children[] = cell($shown[$r][$c], $vals[$r][$c]);
    }
    $table.children[] = $row;
}
```

<!-- notes:
The sheets deck keeps its own cell model and has no doctree bridge, so here is
one. A reader maps its concepts onto kinds: a sheet is a table, the first row a
header row, a cell's displayed text a text node; the cell helper right-aligns
a number, and node makes an empty node of a kind.
Formulas, styles and column widths are left behind, a decision stated in the
comment above the function in sheetreader.j. The text comes from displayRows,
so the table shows what the spreadsheet shows, not the raw floats. Run the
contract on the result before anyone else uses it.
-->

---

## The reader in a pipeline

```text
Item      | Qty | Price
----------+-----+------
Rye loaf  |  12 |  3.20
Pretzel   |  40 |  0.90
Croissant |  25 |  1.45
prices.docx: 3828 bytes
```

```jennifer excerpt
def tree as doctree.Node init node("document");
$tree.children[] = sheetTable($s);
doctree.toJson($tree);   # the contract check
io.printf("%s\n", doctree.render("ansi", $tree));
fs.writeBytes("prices.docx", docs.write(docs.fromDoctree($tree), "docx"));
```

<!-- notes:
The CSV goes into the sheets deck, gets a two-decimal format on the price
column, becomes a doctree table, and from there reaches every writer: the
terminal table here, and a DOCX through the docs deck, two decks that know
nothing of each other. The table has no caption: a CSV gives its only sheet
the name Sheet1, which is not worth showing. One reader of twenty lines bought every target the hub has.
-->

---

## Write a writer: Markdown

```jennifer excerpt
func block(n as doctree.Node) as string {
    if (len($n.attrs) > 0) { refuse($n, " with attrs"); }
    match ($n.kind) {
        when "heading" { return heading($n); }
        when "paragraph" { return inlines($n.children); }
        when "quote" { return quoted(blocks($n.children)); }
        when "admonition" { return alert($n); }
        ...   # code, list, thematic_break
    }
    refuse($n, "");   # throw Error{kind: "mdwrite", ...}
}
```

<!-- notes:
Core has no Markdown writer in 0.29.0, so mdwriter.j writes a subset: headings,
paragraphs, code, quotes, admonitions as alerts, lists and the common inline
kinds, escaping Markdown's punctuation in text. The rule that matters is the
last line: a kind the writer does not handle is refused with an error naming
it, never skipped. A node with attributes is refused too, because Markdown has
nowhere to put an id or a class. It is a sketch, not a complete writer: a code
span holding a backtick, for one, would need longer fences.
-->

---

## A writer that refuses

```text
# Plan

Run *make* in `src/`.

> [!NOTE]
> Needs Go \*1.25\*.
md -> tree -> md -> tree, equal: true
mdwrite: cannot write a "heading" with attrs
# Plan

Run *make*.
mdwrite: cannot write a "topic"
```

<!-- notes:
The Markdown document, a heading, a sentence and an alert whose text has
literal asterisks, survives the full cycle: written back and parsed again,
it gives an equal tree, which is the round trip defined on trees. The rST
document is refused, because its heading carries an id and a class. After a
noAttrs lowering, the caller's explicit decision that ids do not matter, it
converts: rST to Markdown, a pair nothing in core offers. The rST topic has no
Markdown form and stays refused until someone decides what it should become,
such as a quote with a bold title.
-->

---

## Decks plug in: a model of their own, a bridge to the tree

| Deck | Own model | Bridge |
| --- | --- | --- |
| `@deckyard/docs` | `Document`: paragraphs with roles, runs, lists, tables, notes, header, footer | `fromDoctree`, `toDoctree`; `toHtml`, `toPdf` through the tree |
| `@deckyard/sheets` | `Workbook`: cells, formulas, styles, formats | none: tables, as on the reader slide |

```jennifer excerpt
# rST to DOCX, then ODT to PDF
def d as docs.Document init docs.fromDoctree(rst.parse($src));
fs.writeBytes("out.docx", docs.write($d, "docx"));
def t as doctree.Node init docs.toDoctree(docs.open("in.odt"));
fs.writeBytes("out.pdf", doctree.renderPdf($t, $o));
```

<!-- notes:
The docs deck does not use doctree as its model. A word-processing document
has things the tree lacks, underline, comments, tracked changes, a header and
footer, and its formats think in paragraph styles, not nesting. So the deck
converts DOCX, ODT and RTF through its own Document and bridges both ways.
That gives two hubs with a bridge: DOCX to ODT stays inside the deck and keeps
more, while DOCX to Markdown or PDF crosses into the tree and loses what the
tree lacks. Sheets keeps its cell model and bridges only tables.
-->

---

## Consumers: Grimoire and Cantrip

| Tool | Reads with | Works on the tree | Writes with |
| --- | --- | --- | --- |
| Grimoire | `markdown.parse` | maths rewritten into printable text | its own HTML walk; `renderPdfDoc` for the book |
| Cantrip | `markdown.parse` per slide | `findAll` for the title, maths marked | `renderHtml`; `layoutPdf` with its missing-glyph report |

Both keep their own `mathml.j`: maths has no kind yet.

<!-- notes:
Grimoire builds documentation sites and books, Cantrip these slides. Both read
Markdown into the tree and work on it there. Grimoire writes HTML with its own
walk over the same tree, to add anchors and highlighting, and uses doctree's PDF
layout for the book. Cantrip finds each slide's title with findAll instead of
matching hash signs, so a hash in a code block is not a title. The duplicated
maths handling is the clearest sign of a missing kind: each tool finds code
nodes with class math again.
-->

---

## Trade-offs and limits in 0.29.0

| Choice | Gain | Cost |
| --- | --- | --- |
| One struct, 44 kinds | one type, simple JSON, light literals | shared fields; shape checked at runtime |
| Closed kind list | every writer handles every tree | your construct is a `container` or `span` with a class |
| Renderers trust the tree | fast rendering | an unchecked tree renders wrong silently |
| Value semantics | no aliasing bugs in transforms | a transform rebuilds; write it bottom up |
| Fixed caps | hostile input cannot exhaust memory | big books meet them; numbers are constants |

No text writers, metadata, maths kind or source positions yet.

<!-- notes:
Every row is a decision with a price. A shared struct keeps tools simple but
moves the shape into a runtime contract. A closed kind list means a renderer
never meets something it cannot draw, but an extension has to dress as a
container or span. Renderers that trust their input are fast and quietly wrong
on bad trees. Performance is a limit too: fromJson of about half a million
nodes takes around 25 seconds, a figure from the roadmap, so very large books
want the tree kept in memory rather than reloaded.
-->

---

## Next, and read more

- Planned for 0.30.0 (M31, not promised): JSON version 2, metadata on the
  root, `math` and `underline` kinds, source positions, Markdown / rST / MyST
  writers that refuse, loss reports, `transform` and `normalize`, an HTML reader
- Module docs: `doctree.md`, `markdown.md`, `rst.md`, `myst.md` in
  [the interpreter repository](https://github.com/jennifer-language/jennifer)
- The pipeline internals: [Inside a document pipeline](https://academy.jennifer-lang.dev/talks/mplx/doctree/)
- The decks: [deckyard/deck-docs](https://github.com/deckyard/deck-docs),
  [deckyard/deck-sheets](https://github.com/deckyard/deck-sheets)
- Every program from these slides: the talk's `code/` folder

<!-- notes:
The roadmap entry M31 for 0.30.0 lists the gaps this talk ran into: writers back
to text formats that refuse what they cannot express, capability tables and
loss reports, a normal form, metadata and maths in the tree, and an HTML reader.
The writer and the rewrite function in the code folder are sketches of two of
them. The earlier talk covers selectors, readers, PDF and fonts in depth. When
a module and its documentation page disagree, the module wins.
-->
