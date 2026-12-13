---
theme: ivy
mode: light
ratio: 16:9
transition: fade
---

# Jennifer 0.30: what's new, what breaks

![Jennifer](jennifer-logo.png)

The 0.29 deprecations are removed and rewritten for you, the document model
grows up, and editors get a language server and a debug adapter.

December 2026, by [@mplx](https://github.com/mplx).\
Based on **Jennifer 0.30.0**

<!-- notes:
0.30.0 is milestone M31: the document model and the developer tooling around
the language. It removes what 0.29.0 deprecated, as that release promised, and
ships jennifer fix to rewrite the old calls. This talk is for people who
already write Jennifer and want to move their programs and decks to 0.30.0.
Unlike the last two releases, 0.30.0 deprecates nothing new.
-->

---

## The release in one slide

- **Removed:** what 0.29.0 deprecated; `jennifer fix` rewrites every use
- **Stricter:** an unknown type name fails at load; `s3.getBytes` stops at 64 MiB
- **Changed:** the doctree JSON form is version 2; myst and rst read maths,
  contents and refs into new kinds
- **New tools:** `jennifer lsp`, `jennifer debug --dap`, `jennifer fix`,
  `jennifer doc --json`, a lint that reports every parse error
- **New in doctree:** metadata, positions, maths, an HTML reader, Markdown /
  reST / MyST / text writers, loss reports, numbering, link checks, tagged PDF
- **Faster:** channel values and `return f($v)` move; Markdown parses in linear time

<!-- notes:
The first three lines can break a program that ran on 0.29.0. The removals are
loud: lint reports each one as L302, and jennifer fix rewrites them. The type
name rule is loud too, since the program refuses to start. The doctree changes
matter to code that stores trees as JSON or matches on the HTML that myst and
rst produce for maths.
-->

---

## Breaking: the 0.29 deprecations are gone

```text
old.j:10:41: warning: `csv.parseWith` was removed in 0.30.0;
use `csv.parseDialect(x, csv.dialect(delim))`
(`jennifer fix` rewrites it) [L302]
```

| Removed | Use |
| --- | --- |
| `csv.parseWith` / `formatWith` / `readerWith` / ... | the `*Dialect` forms with `csv.dialect(delim)` |
| `jsonrpc.clientWith`, `mcp.connectWith` | `client` / `connect` + `withHeader` |
| `mqtt.connectWith`, `websocket.connectOptions` | `Options.will` / `resumeSession`, `connectWith` |
| `channel.len`, `dot.nodeWith` / `edgeWith` | `channel.size`, `attributedNode` / `attributedEdge` |
| `net.readAll(c, n)`, `compress.pack(a, b, level)` | `readAllWith`, `packWith` with `PackOptions{level}` |
| `websocket.Options.caCert` / `skipVerify` | `tlsOptions.caCert` / `skipVerify` |

<!-- notes:
Everything the 0.29 talk listed as deprecated is removed now: the With
variants that took data instead of options, the positional caps and tuning
values, channel.len and the websocket TLS fields. A removed module function
fails at load; a builtin lost the old arity, so the old shape is an arity error
naming the replacement. The message above is real lint output, wrapped. The
http.Options field allowCrossOriginRedirect is now allowInsecureCrossOriginRedirect.
-->

---

## New: `jennifer fix` rewrites them

```text
$ jennifer fix -w old.j
fixed old.j (4 rewrites)
```

```text
+# pragma-jennifer-version: >=0.29.0
-def rows as list of list of string init csv.parseWith($text, ";");
+def rows as list of list of string init csv.parseDialect($text, csv.dialect(";"));
-io.printf("queued %d\n", channel.len($ch));
+io.printf("queued %d\n", channel.size($ch));
-$o.allowCrossOriginRedirect = true;
+$o.allowInsecureCrossOriginRedirect = true;
```

- Without `-w`: a unified diff; exit 1 while anything is pending
- Renames, an argument moved into its options struct, snippets, struct fields
- A site no rule can place is listed with its position, never guessed

<!-- notes:
fix resolves every call through the parser and lint's typed walk, so aliases,
imports and field accesses are found and strings and comments are left alone.
It raises the version pragma to the release the replacements need. jennifer
fix on a Markdown file shows its jennifer blocks for review and never writes
them. upgrade.md in the code folder holds the program; the hunks above are
from its real diff.
-->

---

## Breaking: types, s3 and doctree

```text
broken.j: runtime error at broken.j:8:11: unknown struct type "Piont"
  func area(p as Piont) as int {
```

- A type that names no struct or enum fails at load, even in code that never
  runs; lint warns first as L121, with `did you mean`
- `s3.getBytes` reads at most 64 MiB, else `"limit"`; `getBytesWith(c, bucket,
  key, s3.GetOptions{maxBytes})` sets it
- doctree JSON is version 2 once a tree uses something new; 0.29.0 refuses it
- myst / rst maths: `<span class="math">\(x\)</span>`, not `<code class="math">`;
  contents give a `toc` node, `<nav class="toc">`
- `doctree.Node` gains `line`, `col`, `meta`: a literal of a module copy
  outside the system module directory must name them

<!-- notes:
The type rule catches a misspelled type in code that tests never reach:
before 0.30.0 a misspelled parameter type failed only when that function was
called. The output is real, with the scratch path shortened. The s3 cap is the
one webdav.get has: 64 MiB by default, raised or lifted with the With form.
-->

---

## New: one tree with metadata and positions

```jennifer excerpt
def opts as markdown.ParseOptions;
$opts.math = true;
$opts.frontMatter = true;
def doc as doctree.Node init markdown.parseWith($md, $opts);
def ho as doctree.HtmlOptions;
$ho.standalone = true;
io.printf("%s", doctree.renderHtml($doc, $ho));
```

```text
<html lang="en">
<head><meta charset="utf-8"><title>Orbits</title></head>
<p>The <strong>third</strong> law: <span class="math">\(T^2 \propto a^3\)</span>.</p>
```

- `Node.meta`: title, authors, date, lang, keywords, from front matter or docinfo
- `Node.line` / `col` on every block; new kinds `math`, `math_inline`, `underline`

<!-- notes:
myst reads front matter, rst its title and docinfo, and Markdown reads YAML
front matter when asked. A standalone page takes its title and language from
the metadata, and layoutPdf fills the PDF Info fields from it. Maths renders
for KaTeX auto-render or MathJax. page.j prints this page, trimmed here, after
a transform that turns emphasis into strong.
-->

---

## New: know what a format loses

```text
markdown loses /root/children/0: toc kind
markdown loses /root/children/2/children/3: ref kind
rst loses /root: document meta/lang
doctree: markdown.write: /root/children/0: markdown has no toc
(onLoss "refuse"; 1 more)
```

- `HTML_CAPS`, `ANSI_CAPS`, `PDF_CAPS`, `TEXT_CAPS`, each writer's
  `WRITE_CAPS`: what a target expresses
- `doctree.losses(tree, caps)`: `Loss{pointer, kind, what}`, nothing written
- Writers refuse a loss by default; `onLoss: "drop"` leaves it out
- `HtmlOptions.onLoss` / `PdfOptions.onLoss: "refuse"` for the renderers

<!-- notes:
A conversion used to drop what the target could not show without a word. Now
the capability tables say what each target writes, and losses lists what a
tree would lose as JSON Pointers into the tree. The text writers refuse by
default; the renderers keep their old behaviour, drop, unless asked to refuse.
docs.j prints exactly these lines.
-->

---

## New: write the tree back as text

```jennifer excerpt
def mo as markdown.WriteOptions;
$mo.onLoss = "drop";
io.printf("%s", markdown.write($doc, $mo));
io.printf("%s", rst.write($doc, rst.WriteOptions{}));
io.printf("%s", doctree.renderText($doc, $topts));
```

| Writer | Reads back with | Options |
| --- | --- | --- |
| `markdown.write` | `markdown.parseWith` | width, bullet, emphasis, strong, headingStyle |
| `rst.write` | `rst.parse` | width, bullet, headingChars |
| `myst.write` | `myst.parse` | width, bullet |
| `doctree.renderText` | none: for people | width, bullet, headingStyle |

Each writer reads its output back and compares it before returning it.

<!-- notes:
Until now doctree could only render: HTML, ANSI and PDF. The three writers
close the loop, so rst converts to Markdown and back, and a tree built by
hand becomes source a person can edit. Every writer takes an extension hook
for nodes it does not know. renderText is plain text with underlined headings,
lists and aligned tables.
-->

---

## New: HTML in, transforms, extensions

```jennifer excerpt
def page as string init '<h2>Notes</h2><script>track()</script><p>Some <em>text</em>.</p>';
def fromWeb as doctree.Node init doctree.fromHtml(html.parse($page), doctree.HtmlReadOptions{});
io.printf("%s", markdown.write($fromWeb, $mo));
```

```text
## Notes

Some *text*.
```

- `fromHtml`: scripts, styles, forms left out; URLs pass `html.safeUrl`;
  `strict` refuses unknown elements
- `transform(tree, fn)` bottom-up, `normalize`, `textOf`
- Extensions: a `container` / `span` with class `x-<owner>-<name>`

<!-- notes:
fromHtml reads everything renderHtml writes, and that reads back to the same
HTML. Normal form joins adjacent text and drops empty inline nodes, so
equal content compares equal with ==. An extension node carries a deck's own
data in data attributes; the text writers refuse it unless a hook writes it.
-->

---

## New: numbering, contents, link checks

```text
- 1 Setup
- 2 Results

1 Setup
=======

Energy is E = mc^2. See Section 2 and the log <#log>.
```

- `doctree.number(tree, NumberOptions{firstLevel, lastLevel, perChapter})`:
  headings `1.2.3`, "Figure 3", "Table 2" in every renderer
- New kinds `toc` and `ref`: a `ref` without text shows "Section 1.2"
- `checkLinks`: `"missing"`, `"duplicate"`, `"fragment"`, with line and column
- `externalLinks`: every URL that leaves the document; nothing is fetched

<!-- notes:
The output is renderText after number, from docs.j, without the Contents
heading: the list comes from a MyST contents directive, and the ref to results shows the section
number. checkLinks reports the missing log anchor as 13:1: missing #log. Link
checking stays offline; externalLinks hands you the URLs to check yourself.
-->

---

## New: PDF links and tagged PDF

- `renderPdf`: a safe URL is a clickable link, a `#id`, `ref`, note or contents
  entry a jump inside the document
- `PdfResult.unresolved`: the `#id` targets that land nowhere

```text
pdf: line 8: missing #data
```

- `PdfOptions.tagged`: tagged PDF claiming PDF/UA-1, a structure tree with
  headings, lists, tables, figures with alt text, formulas and the language
- `PdfOptions.pdfa: "2b"`: PDF/A-2b with XMP metadata and an sRGB intent
- Both need embedded fonts; tagged output refuses an image without alt text
  and skipped heading levels
- `pdf`: `goTo`, `destinations`, `structure`, `beginTag`, `setLang`, `conformance`

<!-- notes:
Tagged PDF is what screen readers and archive rules ask for. It is off by
default because it cannot be met with the standard fonts and refuses
documents an accessible PDF cannot carry, such as an image without alt text.
page.j prints the unresolved link above from layoutPdf, without writing a file.
-->

---

## New: `jennifer lsp`

```toml
[language-server.jennifer-lsp]
command = "jennifer"
args = ["lsp"]
```

| Feature | Built on |
| --- | --- |
| Diagnostics | every parse error, then lint's findings |
| Formatting | `jennifer fmt`, one minimal edit |
| Hover, signature help, completion | library signatures, docblocks, the typer |
| Definition, references, rename | across `include`, `import`, `vendor/` |
| Code actions | `jennifer fix`'s rewrites, `source.fixAll` |

Setup for VS Code™, Neovim, Helix, Zed™ and Sublime Text™ is in `editors/`.

<!-- notes:
The server is part of the default binary, so it always matches the parser,
lint and fmt it ships with. The snippet is the Helix configuration, trimmed.
Each change reparses the whole file: about 93 ms for the markdown module with
its three includes. Positions are UTF-16 by default, UTF-8 when the client
offers it. The TinyGo builds do not include it.
-->

---

## New: `jennifer debug --dap`

```toml
[language.debugger]
name = "jennifer"
transport = "stdio"
command = "jennifer"
args = ["debug", "--dap"]
```

- Breakpoints with conditions, hit counts and logpoints; function breakpoints
- Exception breakpoints: uncaught, all, or by error kind
- Stepping, one thread per task, expandable variables, `evaluate`
- System modules open read-only through source references
- VS Code (F5 in a `.j` file), Zed, Helix and Neovim

<!-- notes:
The interpreter is its own debug adapter, so each editor needs only a few
lines of configuration, here Helix's. The terminal debugger from 0.29.0 stays,
and its print and locals now see every global and local around a spawn. The
debugger talk covers the terminal commands. Default binary only.
-->

---

## New: a parser that keeps going

```text
broken.j:12:22: error: unexpected token RPAREN (")")
in expression [L002]
broken.j:14:1: error: expected SEMI to terminate define,
got IDENT ("io") [L002]
```

- `jennifer lint` reports every lex and parse error in source order, up to 100
- `run`, `test`, `fmt`, `check` still stop at the first
- L121: an unknown type name, with `alias.T` when an import exports it
- L104 accepts `throw s3.errorOf($r);`: a call whose declared return is an error struct
- `jennifer ast` writes each node's span: `startLine`, `startCol`, `endLine`, `endCol`
- Parsing the bundled modules allocates about 40% less memory

<!-- notes:
Error recovery came first because the language server and jennifer fix need a
tree even while the file is broken. For you it means one lint run lists every
syntax error instead of one per run. The output is real, two errors in one
file, wrapped, with the scratch path shortened.
-->

---

## New: the symbol index

```text
0.30.0: 899 builtins
  protobuf.asFloat(protobuf.Field) float
  protobuf.floatField(int, float) protobuf.Field
channel.len -> channel.size
csv.parseWith -> csv.parseDialect(x, csv.dialect(delim))
```

- `jennifer doc --json`: every builtin's signatures and summary, constants,
  structs, what is deprecated or removed, with the replacement and release
- `symbols.json` adds every exported module symbol with its doc text
- Installed as `/usr/share/doc/jennifer/symbols.json`; each release attaches
  `jennifer-<tag>-symbols.json`
- `scripts/gen-api-site.j` builds a searchable API site from several versions

<!-- notes:
Every builtin now has a one-sentence summary, which also feeds hover in the
language server. api.j reads jennifer doc --json, searches the summaries for
float32 and lists what 0.30.0 removed, as shown in part above. The release
assets start with 0.30.0; earlier tags have none.
-->

---

## New in the libraries

```jennifer excerpt
def opts as s3.ListOptions init s3.ListOptions{
    prefix: "2026/", delimiter: "/", continuationToken: ""};
def page as http.Response init s3.listObjectsWith($c, "photos", $opts);
def folders as list of string init s3.commonPrefixes($page.body);
```

- `s3`: one folder level by prefix and delimiter, not the whole bucket
- `protobuf.asText` / `asPackedText`: a uint64 of 2^63 or more, NaN,
  infinities and a float32's shortest digits, as exact text
- `binary.fromFloat` at size 4, `protobuf.floatField`: `3.4028235e38` rounds
  to the largest float32; only a value rounding to infinity throws
- `json.scalar(x)`, also in `yaml`, `toml`, `cbor`, `msgpack`

<!-- notes:
A folder view of a large bucket used to list every key. asText reads values
Jennifer cannot hold as an int or float: libraries.j shows a fixed64 of all
ones as 18446744073709551615 and a float32 0.1 as 0.1 instead of
0.10000000149011612. json.scalar lets a function typed json.Value return a
plain number.
-->

---

## New: a core that copies less

- `channel.send($v)` on `$v`'s last use moves it; `recv` and `select` bind
  without a copy: the `csv` streaming reader's binding copies 6,007 to 2,004
  for 2,000 rows
- `return f(..., $v, ...)` moves `$v` like `$v = f(..., $v, ...)`: 1,000 tail
  calls over 10,000 elements 464 MiB to under 40 MiB
- A spawn that can re-enter the host keeps borrowing in modules: a 150 KB
  Markdown chapter 14.9 s to 2.4 s
- `markdown.parse` is linear in a paragraph's length: 256 KiB of prose 125 s
  to 3.8 s

<!-- notes:
None of this changes code; value semantics hold. The first two extend the
0.29 move rules to channels and tail calls, so a mutate-and-return helper
chain copies its value once. The numbers come from the milestone entries,
measured on the reference machine; the ratios carry over to other hardware
better than the seconds.
-->

---

## Fixed

- `markdown.parse`, `myst.parse`: a tab in a code block, a `$$` block or raw
  HTML is kept, as CommonMark does
- rst `:math:` keeps the TeX's backslashes (`\alpha` came out as `alpha`)
- `jennifer debug`: `print` and `locals` in a task see every global and local
  around its `spawn`
- `jennifer debug`: `print` of a library the program does not `use` names
  the missing `use`
- L104 no longer flags `throw` of a call returning an error struct
- Tests wait for events; `JENNIFER_TEST_SLOWDOWN` stretches their time bounds

<!-- notes:
The tab fix matters for Makefiles and Go code in fenced blocks, which came
out with spaces; markdown.write and myst.write now write such lines instead
of refusing them. JENNIFER_TEST_SLOWDOWN replaces JENNIFER_TEST_TIME_SCALE
for the module tests, for slow or emulated machines.
-->

---

## Upgrading a program or a deck

1. Run `jennifer lint`: every `L302` is a removed call or field
2. Run `jennifer fix -w` on the files, then review the diff and the listed sites
3. Fix the types lint reports as `L121`; they now fail at load
4. Pass `s3.GetOptions{maxBytes}` where an object can exceed 64 MiB
5. Check stored doctree JSON and CSS for `math` and `toc` output
6. Raise `[engines] jennifer` or the pragma to `>=0.30.0` for the new APIs

<!-- notes:
Lint and fix handle the removals, and the type rule fails loudly at start.
The s3 cap and the doctree changes need a search and a test run, because the
code still loads. A tree written by 0.30.0 with nothing new still reads on
0.29.0, so stored JSON only becomes a problem once you use the new kinds.
-->

---

## Read more

- Changes: the [Jennifer 0.30.0 release notes](https://github.com/jennifer-language/jennifer/releases/tag/0.30.0)
- Milestone M31: [milestones.md](https://github.com/jennifer-language/jennifer/blob/main/docs/milestones.md)
- Documentation: [docs.jennifer-lang.dev](https://docs.jennifer-lang.dev/)
- doctree: [the conversion hub talk](https://academy.jennifer-lang.dev/talks/mplx/doctree-hub/)
- The previous release: Jennifer 0.29 in the [Jennifer Academy](https://academy.jennifer-lang.dev/)

Based on Jennifer 0.30.0, December 2026.

<!-- notes:
The release notes have the complete list, with the milestone entry behind each
change. This talk picked what most programs meet. It describes 0.30.0 and is
not updated for later releases: each release gets its own talk, so read them
in order when you skip a version, starting with the 0.27 talk.
-->
