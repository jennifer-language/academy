# Lists, maps, heaps and friends: the code

Every program from the slides, as a complete file. They need Jennifer 0.29.0
(the `heap` library, `lists.unique`, `maps.intersect`, `channel.size`) and no
setup, and run from this folder.

- `values.j`: "First: every box is a value", prints `a has 3, b has 4`.
  Run: `jennifer run values.j`
- `lists.j`: "List: things in order". Run: `jennifer run lists.j`
- `maps.j`: "Map: values under keys". Run: `jennifer run maps.j`
- `sets.j`: "Map as a set", `lists.unique`, `maps.intersect` and
  `maps.merge`. Run: `jennifer run sets.j`
- `records.j`: "Struct: a record with names" and "List of struct: a small
  table", books sorted by year. Run: `jennifer run records.j`
- `shapes.j`: "Enum: one of several shapes", describes three shapes.
  Run: `jennifer run shapes.j`
- `queue.j`: "Heap: the most urgent first". Run: `jennifer run queue.j`
- `recent.j`: "Ring buffer: the last N", with the bundled `ringbuffer`
  module. Run: `jennifer run recent.j`
- `pipeline.j`: "Channel: between tasks", three tasks send squares, the
  program adds them up. Run: `jennifer run pipeline.j`
- `text.j`: "String and bytes", characters versus UTF-8 bytes.
  Run: `jennifer run text.j`
