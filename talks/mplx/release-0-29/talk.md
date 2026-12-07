---
theme: ivy
mode: light
ratio: 16:9
transition: fade
---

# Jennifer 0.29: what's new, what's deprecated, what breaks

![Jennifer](jennifer-logo.png)

The 0.28 deprecations are removed, every bundled module is validated, and
functions declare what they return.

December 2026, by [@mplx](https://github.com/mplx).\
Based on **Jennifer 0.29.0**

<!-- notes:
0.29.0 is milestone M30. It removes what 0.28.0 deprecated, as that release
promised, refuses malformed input in every bundled module, and adds typed
functions, a debugger, a sampling profiler, streaming, three binary formats and
post-quantum cryptography. This talk is for people who already write Jennifer
and want to move their programs and decks to 0.29.0.
-->

---

## The release in one slide

- **Removed:** what 0.28.0 deprecated, and the bundled `gpio` module
- **Stricter:** every bundled module refuses input it used to guess at
- **Changed:** module tasks cannot write the entry program's globals, sources
  must be UTF-8, a signal exit is 128 + the signal
- **Deprecated:** `xWith` variants that take data, positional caps, `channel.len`
- **New:** post-quantum cryptography, typed functions, `jennifer debug`,
  `profile --sample`, streaming HTTP and XML, `cbor`, `msgpack`, `protobuf`
- **Faster:** values move at their last use instead of being copied

<!-- notes:
The first three lines can break a program that ran on 0.28.0. The removals are
loud: lint reports each one as L302 with its replacement, and a removed call
fails at load time. The stricter modules and the changed behaviour are quieter,
because the code still loads and only a particular input or path now throws.
The deprecations break nothing yet; they are removed in 0.30.0.
-->

---

## Breaking: the 0.28 deprecations are gone

```text
old.j:7:29: warning: `http.requestWith` was removed in 0.29.0;
use `http.send` with `http.Options{timeoutMs, maxBytes}` [L302]
```

| Removed | Use |
| --- | --- |
| `http.requestWith`, `requestTls`, ... `requestWithBytes` | `send` / `sendBytes` with `http.Options` |
| `net` trailing timeouts, `net.eof` | `connectWith`, `startTLSWith`, `setIdleTimeout`, an empty `readBytes` |
| `time.fromUnixMillis` / `unixMillis` | `fromUnixMilliseconds` / `unixMilliseconds` |
| `sql` `"mariadb"`, `"postgresql"`, `sql.setQueryTimeout` | `"mysql"`, `"postgres"`, `Options.queryTimeoutMs` |
| `crypto` `"rsa-sha256"` / `384` / `512`, a `string` password | `"rsa-pkcs1-sha*"`, `bytes` |

<!-- notes:
Everything the 0.28 talk listed as deprecated is removed now. jennifer lint
reports each leftover as L302, a warning, with the replacement in the message,
so one lint run over a project lists every line to change. The message above
is the real output for a call of http.requestWith, wrapped to fit the slide.
-->

---

## Breaking: more removals

| Removed | Use |
| --- | --- |
| `os.spawn(argv, map)`, `fs.watch(path, ms)`, `os.hasFlag` | `spawnWith`, `watchWith`, `args` |
| `xml.decode(s, ns)`, `unpack` / `decode` caps, `"tgz"` | `decodeWith`, `unpackWith`, `"tar.gz"` |
| `images.rgba`, `decimal.toString`, `convert.toInt(2.5)` | `images.Color{...}`, `%v`, `math.trunc` / `round` |
| `ml` trailing hyper-parameters, `ml.free` | the `*With` fits; nothing |
| `httpd.listenTLS*`, `serve*Etag`, `stats.multipleRegression` | `listenWith`, `etag: true`, `ml.linearRegression` |
| `http.TlsOptions`, the `tls` field of `oauth`, `soap`, `webdav` | `tlsOptions`, a `net.TLSOptions` |
| `gpio.chip`, pin-only calls, the `gpio` module | `gpio.open(path)`; `@skiffyard/gpiosysfs` |

<!-- notes:
convert.toInt of a fractional float throws instead of truncating; say which
rounding you mean. The struct field renames fail at load: an oauth.Config,
soap.Client or webdav.Client literal that sets tls must use tlsOptions, the
same net.TLSOptions that http, net and websocket take. httpd.listenWith takes certPem and keyPem, and serveFile and
serveDir send ETags on a server opened with etag true. The sysfs gpio module
lives on unchanged as a skiffyard deck; new code opens the character device
with the gpio library.
-->

---

## Breaking: the language and the tools

- A task started in a module (a `web` handler, a `jsonrpc` method) cannot
  assign an entry-program global or write into one: `"runtime"`. It still reads
  them. Shared state goes into `kv`, `session` or a channel
- A source file is UTF-8 with LF or CRLF: Latin-1 and a lone CR are lex errors
- Name errors in a `spawn` body are parse errors:

```text
sp.j: parse error at sp.j:5:12: undefined variable "count"
```

- 1,087 module functions declare their return type: a path returning another
  type throws there. Their pragma is `>=0.29.0`
- `## lint-disable:` suppresses nothing; `fmt -l` lists files the old `fmt` left

<!-- notes:
Two handlers writing the same global used to race, and could crash the
interpreter with concurrent map writes. Now the write is refused, so state
shared between requests must live in a store meant for it. A spawn body is now
resolved like any other code, so an undefined variable fails before the
program starts instead of when, or if, the task runs. The output is real, with
the scratch path shortened.
-->

---

## Breaking: stricter bundled modules

| Module | Now |
| --- | --- |
| `orm` | a NULL column is absent from a row map (was `""`: `maps.has`); unknown keys, empty writes throw |
| `web` | a path with an empty segment (`//admin`) is answered 400 |
| `feed` | every error is kind `"feed"` (was `"value"`, or `"xml"`) |
| `redis`, `memcache` | a failed read closes the session (`"closed"` after) |
| `tengine` | a malformed template throws before any output; per-render caps |
| `mime`, `mqtt`, `imap` | CR / LF / NUL in an address name and MQTT QoS 2 refused; `imap.folders` decoded |
| `font`, `pdf`, `ical`, `args` | malformed fonts and PNG data, repeated properties, unmatchable definitions |

<!-- notes:
Every bundled module went through a full validation for this release. Input
that used to pass silently, or was read as best the module could, is refused
with the module's own kind. The orm row change is the one most programs meet:
a NULL column used to read as an empty string and is now missing from the
map. For Redis™ and memcache, a session that failed a read is closed rather
than reused with a reply still in flight.
-->

---

## Breaking: protocols, formats, processes

```jennifer excerpt
def r as os.Result init os.run(["sh", "-c", "kill -TERM $$"]);
io.printf("killed by SIGTERM: exit %d\n", $r.exitCode);
```

```text
killed by SIGTERM: exit 143
```

- `httpd`: a malformed query is answered 400; `header` joins repeated lines
- `time`: a UTC offset is whole minutes within 23:59; `fromIso` is strict
- `asn1.decode` refuses non-canonical encodings; `xml.decode` checks the prolog
- `archive.unpack` refuses a repeated or non-UTF-8 member name
- `httpd` TLS 1.2 offers AEAD suites only; a CBC-only client is refused

<!-- notes:
A child killed by a signal used to report exit code minus one; now it reports
128 plus the signal number, as shells do, in os.run and os.wait. breaking.j
shows it, along with an offset of plus 24 hours refused by time.fromIso and the
feed module's own error kind. The httpd query change replaces silently dropped
pairs with a 400 answer.
-->

---

## Breaking: options structs in place

| Call | 0.29.0 |
| --- | --- |
| `ntp.queryWith` | `ntp.Options{port, timeoutMs}`; a 0 timeout is 5000 ms (was none) |
| `websocket.connectWith` | `websocket.Options` |
| `snmp.clientWith` | `snmp.Options{port, version1, timeoutMs, attempts, maxWalkRows}` |
| `s3.putWith` / `putBytesWith` | `s3.PutOptions{contentType, metadata}` |
| `flatdb.openWith` / `lockWith` / `updateWith` | `flatdb.Options{maxBytes, waitMs}`, options last |
| `webdav.get` | keeps 64 MiB; `getWith(c, path, webdav.GetOptions{maxBytes})` |

Zero is the base form, `math.MAX_INT` lifts a cap, a negative value throws.

<!-- notes:
A With function now takes exactly one options struct, last, whose zero value
behaves like the base call. These six changed in place, so their old argument
lists no longer load. A host with a port is refused by ntp and snmp, which take
the port as a field. flatdb's waitMs of zero is now the 5 second default; ask
for a single try with 1.
-->

---

## Deprecated: a `With` takes options

| Deprecated | Use |
| --- | --- |
| `csv.parseWith` / `formatWith(x, delim)` | `parseDialect` / `formatDialect(x, csv.dialect(delim))` |
| `csv.formatSafeWith` / `readerWith` / `writerWith` | the `*Dialect` forms with a `csv.Dialect` |
| `imap.appendWith`, `multipart.buildWith`, `soap.handleWith` | `appendFlagged`, `buildBoundary`, `handleUnderstood` |
| `jsonrpc.clientWith`, `mcp.connectWith` | `client` / `connect` + `withHeader` |
| `oauth.authorizeWith` / `exchangeCodeWith`, `webapi.failWith` | `authorizeParams` / `exchangeCodeRaw`, `failFields` |
| `mqtt.connectWith`, `websocket.connectOptions` | `Options.will` / `resumeSession`, `connectWith` |
| `dot.nodeWith` / `edgeWith`, `ical.calendarWith` | `attributedNode` / `attributedEdge`, `ical.Calendar{prodid}` |

<!-- notes:
A name ending in With now always means one options struct. These variants took
other data, a delimiter, flags or a boundary, so they get names that say what
they take. They still work in 0.29.0 and are removed in 0.30.0; lint reports
each use as L301, an info finding, so a gate that fails on warnings keeps
passing while you migrate.
-->

---

## Deprecated: positional caps and tuning

| Deprecated | Use |
| --- | --- |
| `net.readAll(conn, maxBytes)` | `net.readAllWith(conn, net.ReadOptions{maxBytes})` |
| `compress.pack(algo, b, level)`, `stream(algo, level)` | `packWith` / `streamWith` with `compress.PackOptions{level}` |
| `images.encode(f, img, quality)`, `resize` / `fit` with a filter | `encodeWith`, `resizeWith` / `fitWith` |
| `decimal.div(a, b, scale)`, `decimal.round(d, scale, mode)` | `divRound`, `roundWith` |

```text
old.j:10:19: info: `channel.len` is deprecated and removed in 0.30.0;
use `channel.size` [L301]
```

<!-- notes:
A trailing number cannot say what it means, so a tuning value moves into the
options struct of the With form. A container now counts its items with size,
as heap and ringbuffer do, so channel.len gives way to channel.size. Lint also
reports deprecated struct fields as L301, such as websocket.Options caCert and
skipVerify, which move into tlsOptions. The message is the real output,
wrapped to fit.
-->

---

## New: post-quantum cryptography

- `crypto.wrap` / `unwrap` `"hpke-mlkem768x25519"`: hybrid HPKE, one call
- `"hpke-mlkem1024p384"` and `"hpke-mlkem768p256"`: the NIST-curve hybrids
- `"mlkem1024"` in `keypair` / `encapsulate` / `decapsulate`
- `"mldsa44"`, `"mldsa65"`, `"mldsa87"` in `keypair` / `sign` / `verify`;
  keys as PEM, `crypto.csr` with ML-DSA
- TLS in `httpd` and `net` negotiates `X25519MLKEM768` by default;
  `minVersion` and `keyExchange` (`"hybrid"`, `"classical"`) in the options

The whole story: the [post-quantum talk](https://academy.jennifer-lang.dev/talks/mplx/post-quantum/).

<!-- notes:
This is the largest addition of the release, and it has its own talk, which
explains the threat, the standards, which call to use today and which later,
and a migration checklist. All of it is in the default binary only. The TLS
change needs no code: a client or server that offers the hybrid key exchange
gets it.
-->

---

## New: typed functions

```jennifer excerpt
func parsePoint(s as string) as Point {
    def parts as list of string init strings.split($s, ",");
    return Point{x: convert.toInt($parts[0]), y: convert.toInt($parts[1])};
}
def guard as func(string, int) as bool init longEnough;
io.printf("%v\n", lists.map([1.0, 4.0, 9.0], math.sqrt));
```

```text
result: function "lengthOf" must return int, got string
runtime: cannot assign func parsePoint(string) as Point
to func(string, int) as bool variable "guard"
```

<!-- notes:
A function may declare its result with as T, or as null for none, and every
return is checked like a def. A wrong result throws the new kind result. A
func signature belongs to the binding and refuses a function that does not
fit. Library and module functions are values now, so math.sqrt goes straight
into lists.map. Lint adds L118 to L120. typed.j prints this, wrapped here.
-->

---

## New: a debugger and a sampling profiler

```text
(debug) break parsePoint
breakpoint 1 at parsePoint, typed.j:16:5
(debug) continue
[task 1] breakpoint 1: parsePoint at typed.j:16:5
   16 |     def parts as list of string init strings.split($s, ",");
(debug) catch result
catch: stop where an error of kind result is thrown
(debug) continue
[task 1] error thrown, kind "result": function "lengthOf" must return int, got string
```

- `jennifer debug prog.j`: `step`, `next`, `finish`, `print`, `locals`, `stack`, `tasks`
- `jennifer profile --sample [--rate MS]`: about 3% overhead, for running servers

<!-- notes:
The debugger reads its commands from the terminal, so the program keeps stdin
and stdout, and a breakpoint pauses only the task that hits it. print never
changes state. The session above is cut from the real run of debug.txt on
typed.j. The sampling profiler charges clock ticks instead of timing every
statement, so it ranks what an unprofiled run spends.
-->

---

## New: streaming and binary formats

```jennifer excerpt
def cb as bytes init cbor.encode(cbor.map($reading));
io.printf("celsius %d\n", cbor.asInt(cbor.decode($cb), "/celsius"));
def r as xml.Reader init xml.reader('<log><e n="1"/><g><e n="2"/></g><e n="3"/></log>');
def ev as xml.Event init xml.nextElement($r, "e");
```

- `cbor`, `msgpack`: the `json` surface; `protobuf` by field number
- `xml.reader`: a 10 MB GPX file reads in 43 MB instead of 145 MB
- `http.openStream` / `readStream`, the `sse` module, `http.sendFile` /
  `sendParts`: a 200 MiB upload peaks at 35 MiB instead of 628 MiB

<!-- notes:
cbor and msgpack decode onto the same tree as json, so the pointer reads and
writes are the ones you know. protobuf needs no schema. The streaming calls
hold one piece at a time instead of the whole body or document. formats.j
encodes one map three ways, builds a protobuf message and reads XML elements
at any depth.
-->

---

## New: heap, sets, graphemes, zones

```jennifer excerpt
def h as heap.Heap init heap.new(priorityOf);
$h = heap.push($h, Job{name: "alert", priority: 1});
io.printf("%v\n", lists.unique(["b", "a", "b", "c", "a"]));
io.printf("%s\n", time.iso(time.inZone($t, "Europe/Vienna")));
```

```text
["b", "a", "c"]
2026-07-01T14:00:00+02:00
```

`strings.graphemes`: "e" + U+0301 + a two-letter flag + "!" is 5 runes, 3 graphemes.

<!-- notes:
heap is a priority queue as a value: push and pop return the new heap, and a
copy costs nothing. maps.intersect joins lists.unique for sets. time.inZone
takes an IANA name with its daylight-saving rules, and parseIn reads wall-clock
text in a zone. libraries.j runs all of these with no network.
-->

---

## New in the libraries

- `net`: Unix domain sockets (`unix:path`, `unix:@name`, `unixgram:`),
  `peerCred`, file-descriptor passing, `inheritedFd` for socket activation
- `plugin.load(path)`: a module chosen at run time, resolved like an `import`
- `crypto` `"rc4"` and `compress` `"lzw"`: what PDF files need
- `csv.fromJson` / `toJson`, `writeRowSafe`; `doctree.toJson` / `fromJson`
- `flatdb.toSql`: the store as an SQL dump; `archive.Entry.stored` for ODF, EPUB
- `jsonrpc.withHeader`, `mcp.withHeader`; `httpd.host`

<!-- notes:
Unix sockets work on the existing net handles, so a client changes only its
address; peerCred is Linux™ only. plugin loads a module whose path is
computed at run time, with no sandbox. RC4 is tagged weak and exists for
reading legacy formats. A stored zip member lets archive.pack write the
mimetype entry that ODF and EPUB require.
-->

---

## New: a core that copies less

- A value moves at its last use; read-only nested collections are borrowed
- `$x = f($x, ...)` updates in place: 20,000 `lists.push` 16.5 s to 0.03 s,
  `maps.delete` 44.9 s to 1.0 s
- A `spawn` copies only the locals it reads: 300 spawns beside a
  1,000,000-element local 3 s to 0.04 s
- Benchmark suite against the previous reference run: `primes` 2387 to
  1531 ms, the borrow-gap suite 393 to 10 ms, wall clock 6.13 s to 3.79 s
- The whole suite runs 3.0 times faster than 0.27.0 (3.7 times on `jennifer-tiny`)

<!-- notes:
None of this changes code. An accumulator helper, a defensive local copy or a
helper that only reads a large argument no longer pays for a copy. The numbers
come from the milestone entries and the benchmark page, measured on the
reference machine; the ratios carry over to other hardware better than the
milliseconds.
-->

---

## Fixed

- `http`: a write failing mid-body closes the socket; the next request no
  longer goes into the half-sent body, `Authorization` included
- `mime`, `label`, `pdf`: field data could inject parts, ZPL commands, objects
- `redis`, `memcache`: after a timeout a call could read an earlier reply
- `barcode`: QR codes from version 2 up did not always scan
- Runaway recursion in arguments, literals or `try` is a catchable `"limit"`
- Tasks spawned in a module are waited for at exit and their errors reported

<!-- notes:
The module validation found the first four, several of them security bugs. The
recursion fix turns what was an uncatchable Go stack overflow into the same
call stack too deep error as any other deep recursion. A task spawned inside a
module used to end silently with exit code zero when the program finished.
-->

---

## Upgrading a program or a deck

1. Run `jennifer lint`: `L302` for removed calls, `L301` for 0.30.0's removals
2. Rename `tls` to `tlsOptions`; replace the `gpio` module or its chip calls
3. Move state that handlers write into globals to `kv`, `session` or a channel
4. Search for checks of exit code `-1`, `""` for NULL in `orm` rows, and catches
   comparing `"value"` / `"xml"` around `feed` or `"http"` around `s3`
5. Run `jennifer fmt -l` again; convert sources that are not UTF-8
6. Raise `[engines] jennifer` or the pragma to `>=0.29.0` for `as T` results

<!-- notes:
Lint finds the removals, and the field renames fail at load time. The global
writes, error kinds and stricter modules need a search and a test run, because
the code still loads. A module that declares a return type cannot be parsed by
0.28.0, so a deck that uses one must raise its floor.
-->

---

## Read more

- Changes: [CHANGELOG.md](https://github.com/jennifer-language/jennifer/blob/main/CHANGELOG.md)
  and [Jennifer 0.29.0](https://github.com/jennifer-language/jennifer/releases/tag/0.29.0)
- Milestone M30: [milestones.md](https://github.com/jennifer-language/jennifer/blob/main/docs/milestones.md)
- Documentation: [docs.jennifer-lang.dev](https://docs.jennifer-lang.dev/)
- Post-quantum: [the talk](https://academy.jennifer-lang.dev/talks/mplx/post-quantum/)
- The previous release: Jennifer 0.28 in the [Jennifer Academy](https://academy.jennifer-lang.dev/)

Based on Jennifer 0.29.0, December 2026.

<!-- notes:
The changelog has the complete list, with the milestone entry behind each
change. This talk picked what most programs meet. It describes 0.29.0 and is
not updated for later releases: each release gets its own talk, so read them
in order when you skip a version, starting with the 0.27 talk.
-->
