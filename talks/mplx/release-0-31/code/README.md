# Jennifer 0.31: the code

The programs behind the slides. They need no decks and no server elsewhere, and
run with Jennifer 0.31.0 from this folder.

- `language.j`: func literals, struct field defaults, an optional options
  parameter, a callback that may be `null` and `for` over a channel ("New: func
  literals" to "New: `for` over a channel"). Run: `jennifer run language.j`
- `upgrade.md`: a program written for 0.30.0 that uses deprecated names
  ("`jennifer fix` rewrites them"). Run: `jennifer fix upgrade.md` shows the
  rewrite for review; copy the block into `old.j`, run `jennifer lint old.j`
  for the L301 findings and `jennifer fix -w old.j` to apply it. The program
  writes `tea.svg`.
- `refused.j`: a `.env` file with mode 0644 and credentials over plaintext,
  refused before anything is read or sent ("Breaking: files and credentials").
  It writes and removes `shop.env`. Run: `jennifer run refused.j`
- `orm.j`: the DDL of one schema for PostgreSQL and MySQL, without a database
  ("Reworked: one `orm` schema, two servers"). Run: `jennifer run orm.j`
- `api.j`: `webapi.attach` and handlers that capture their data, on a free
  loopback port ("New: handlers that carry their settings"). Run: `jennifer run
  api.j`
- `gantt.j`: the schedule on the slide, written to `plan.svg` ("New:
  `plot.gantt`"). Run: `jennifer run gantt.j`
- `libraries.j`: `maps.get`, `lists.runs`, `math.powInt`, `strings.normalize`,
  `kv.update` and `os.listEnv` ("New in the libraries"). Run: `jennifer run
  libraries.j`
