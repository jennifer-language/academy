# The debugger: the code

The programs behind the slides. Each has one bug for the debugger to find.
They need no server, no decks and no network, and run with Jennifer 0.29.0
from this folder. The file names match the positions in the slides
(`peak.j:10:5`). `jennifer debug` reads its commands from the terminal; type
them at the `(debug)` prompt as the slides show.

- `peak.j`: finds the warmest day of a week, but its loop stops one element
  early ("A bug: the warmest day", "Finding it with a breakpoint").
  Run: `jennifer run peak.j`, then `jennifer debug peak.j`
- `invoice.j`: adds up an invoice; the bulk discount is applied to the
  running total instead of the line ("A bug: a wrong total", "Stepping in
  from the start", "A breakpoint in the discount", "Frames and moved values",
  "print: look, never touch").
  Run: `jennifer run invoice.j`, then `jennifer debug invoice.j`
- `chunks.j`: sums 1 to 12 in spawned tasks of four numbers each; the slice
  drops the last number of every chunk ("A bug in a spawned task", "A
  stopped task", "What a task sees").
  Run: `jennifer run chunks.j`, then `jennifer debug chunks.j`
- `ports.j`: parses a comma-separated port list; a trailing comma makes an
  empty field, and the `try` hides which one ("catch: stop where it throws",
  "Scripted sessions and the end").
  Run: `jennifer debug ports.j` and type `catch`, then `continue`
- `catch.txt`: the commands of the scripted session.
  Run: `jennifer debug --commands catch.txt ports.j`
