# A basic introduction to doctree: the code

The programs behind the slides, for Jennifer 0.29.0. Each one runs on its own
with `jennifer run <file>`; no decks are needed. `render.j`, `save.j` and
`convert.j` write files into the current directory, so run them from a
scratch folder (`jennifer run ../code/render.j`) if you do not want the
output here.

| File | Slides | How to run | Writes |
| --- | --- | --- | --- |
| `first.j` | A first tree, Walking the children | `jennifer run first.j` | |
| `find.j` | Finding nodes with selectors, Selectors look one level down | `jennifer run find.j` | |
| `links.j` | Finding nodes anywhere | `jennifer run links.j` | |
| `byhand.j` | Building a tree by hand | `jennifer run byhand.j` | |
| `demote.j` | Changing a tree: return a new one | `jennifer run demote.j` | |
| `toc.j` | Adding a table of contents | `jennifer run toc.j` | |
| `render.j` | One tree, three outputs | `jennifer run render.j` | `hello.pdf` |
| `save.j` | Saving and loading: JSON | `jennifer run save.j` | `doc.json` |
| `convert.j` | One Markdown file, three outputs; The result | `jennifer run convert.j guide.md` | `guide.html`, `guide.pdf` |
| `mistakes.j` | Errors you will meet, Common mistakes | `jennifer run mistakes.j` | |

`guide.md` is the sample input for `convert.j`. The terminal output is styled
on a terminal and plain when piped; `FORCE_COLOR=1` keeps the styling,
`NO_COLOR=1` drops it.
