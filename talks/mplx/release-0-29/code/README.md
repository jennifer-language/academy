# Jennifer 0.29: the code

The programs behind the slides. They need no decks, no network and no server,
and run with Jennifer 0.29.0 from this folder.

- `breaking.j`: a child killed by a signal exits 128 + the signal, rounding a
  float to an int with `math.trunc` / `math.round` now that `convert.toInt`
  refuses a fraction, a UTC offset of `+24:00` refused, and the `feed` module's
  own error kind for a broken feed ("Breaking: protocols, formats,
  processes"; uses `sh`, Unix only). Run: `jennifer run breaking.j`
- `typed.j`: declared return types (`as Point`, `as null`), the `"result"`
  kind when a function returns the wrong type, a `func(string, int) as bool`
  signature refusing a function that does not fit, and `math.sqrt` /
  `strings.upper` passed to `lists.map` as values ("New: typed functions").
  Run: `jennifer run typed.j`
- `debug.txt`: the commands of the scripted debugger session on `typed.j`: a
  breakpoint on a function, `next`, `print`, `locals`, `catch result`, `stack`
  ("New: a debugger and a sampling profiler"). Run: `jennifer debug --commands
  debug.txt typed.j`
- `formats.j`: one map in JSON, CBOR and MessagePack, read back by JSON
  Pointer; a Protocol Buffers message built and read by field number; the
  streaming `xml` reader picking elements at any depth ("New: streaming and
  binary formats"). Run: `jennifer run formats.j`
- `libraries.j`: a `heap` priority queue, `lists.unique` and `maps.intersect`,
  `strings.graphemes`, and IANA time zones with `time.inZone` and
  `time.parseIn` ("New: heap, sets, graphemes, zones"). Run: `jennifer run
  libraries.j`
