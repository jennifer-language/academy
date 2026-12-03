# One tree between formats: the code

The programs behind the slides, for Jennifer 0.29.0. Run each from this folder
with `jennifer run <file>.j`. Most use only the modules bundled with the
interpreter; `loss.j` and `sheetreader.j` also use the `@deckyard/docs` and
`@deckyard/sheets` decks listed in `deck.toml`, so run `jvc install` once in
this folder to fill `vendor/`. No server is needed.

- `hub.j`: a converter as a `read` and a `write` around the tree; three
  readers giving equal trees, rST's extra attributes, JSON as a reader and a
  writer ("A converter is a read and a write").
- `contract.j`: five hand-built trees that break the rules, refused by
  `toJson`, and what `render("html")` makes of the same trees ("The contract,
  checked", "Renderers trust the tree").
- `strict.j`: a loader for trees from elsewhere that answers kind `"limit"`
  and kind `"doctree"` differently ("Two kinds of no").
- `save.j` and `load.j`: two processes exchanging a tree as JSON over a pipe
  ("Between processes"). Run: `jennifer run save.j | jennifer run load.j`.
  The `jq` line on the slide is optional and needs `jq` installed.
- `loss.j`: Markdown through DOCX, ODT and RTF and back, counting node kinds
  and listing the top-level blocks ("Measure the loss"). Needs `jvc install`.
- `rewrite.j`: a bottom-up rewrite taking a function value, dropping raw HTML
  and demoting headings, with `toJson` catching the bad level ("Decide the
  loss: transform between read and write").
- `sheetreader.j` with `prices.csv`: a reader that turns a sheet into a
  doctree table, rendered for the terminal and written as `prices.docx`
  ("Write a reader"). Needs `jvc install`. `prices.docx` is build output.
- `mdwriter.j`: a strict doctree to Markdown writer for a subset of kinds,
  its round trip, and its refusals ("Write a writer", "A writer that
  refuses").
