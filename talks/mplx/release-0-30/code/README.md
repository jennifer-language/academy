# Jennifer 0.30: the code

The programs behind the slides. They need no decks, no network and no server,
and run with Jennifer 0.30.0 from this folder.

- `upgrade.md`: a program written for 0.29.0 whose calls 0.30.0 removed:
  `csv.parseWith`, `channel.len`, `compress.pack` with a level and
  `http.Options.allowCrossOriginRedirect` ("Breaking: the 0.29 deprecations
  are gone", "New: `jennifer fix` rewrites them"). Run: `jennifer fix
  upgrade.md` shows the rewrite for review; copy the block into `old.j` and
  run `jennifer lint old.j` for the L302 findings, then `jennifer fix -w
  old.j` to apply it.
- `docs.j`: one MyST document with front matter, contents, maths and a
  cross-reference: its metadata and positions, `checkLinks`, the losses of
  Markdown and reST, a refused and a dropping `markdown.write`, `number` and
  `renderText`, an HTML page read with `fromHtml`, and the JSON form's version
  ("New: know what a format loses", "New: write the tree back as text", "New:
  HTML in, transforms, extensions", "New: numbering, contents, link checks").
  Run: `jennifer run docs.j`
- `page.j`: Markdown with maths and YAML front matter, a `doctree.transform`,
  a standalone HTML page and the `#id` link `layoutPdf` cannot resolve ("New:
  one tree with metadata and positions", "New: PDF links and tagged PDF").
  Run: `jennifer run page.j`. `markdown.parseWith` is the 0.30.0 name; from
  0.31.0 on it is `markdown.parse` (0.32.0 removes the old one), which
  `jennifer fix` rewrites.
- `api.j`: reads `jennifer doc --json`, searches the builtins' summaries and
  lists what 0.30.0 removed with the replacements ("New: the symbol index").
  Run: `jennifer run api.j` (it runs the `jennifer` on `PATH`; set
  `JENNIFER=/path/to/jennifer` for another binary)
- `libraries.j`: `json.scalar` from a function typed `json.Value`,
  `protobuf.asText` for a uint64 above the int range, a NaN double and a
  float32, and `binary.fromFloat` rounding to the largest float32 ("New in the
  libraries"). Run: `jennifer run libraries.j`
