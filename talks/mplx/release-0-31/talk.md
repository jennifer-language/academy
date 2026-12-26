---
theme: ivy
mode: light
ratio: 16:9
transition: fade
---

# Jennifer 0.31: what's new, what breaks

![Jennifer](jennifer-logo.png)

Functions become values you write in place, options declare their defaults,
and every operation has one name.

December 2026, by [@mplx](https://github.com/mplx).\
Based on **Jennifer 0.31.0**

<!-- notes:
0.31.0 is milestone M32. It adds to the language itself, which the last two
releases hardly did: func literals, struct field defaults and an optional last
parameter. The libraries then use them, so many functions lose their second
name. This talk is for people who already write Jennifer and want to move
their programs and decks to 0.31.0.
-->

---

## The release in one slide

- **Language:** func literals, struct field defaults, `opts? as Options`,
  callbacks that may be `null`, `for` over a channel
- **Deprecated:** the `xWith(a, Options)` names, arguments in an odd order,
  duration fields without a unit; `jennifer fix` rewrites them
- **Breaking:** the `orm`, `.env` file modes, credentials over plaintext, and
  input that used to be dropped, clamped or guessed
- **New:** `jennifer doc NAME`, `plot.gantt`, `webapi.attach`, `kv.update`,
  `strings.normalize`, a VS Code™ extension in each release
- **Faster:** top-level `$v = f($v)`, maps, `markdown.write`

<!-- notes:
The deprecated names keep working in 0.31.0 and go away in 0.32.0, so that line
is a reminder, not an emergency. The breaking line is the one to read closely:
most of it throws where an older release carried on with a wrong or insecure
result. The rest of the talk takes these lines in order and ends with the
upgrade steps.
-->

---

## New: func literals

```jennifer excerpt
func atLeast(limit as int) as func(int) as bool {
    return func(n as int) as bool { return $n >= $limit; };
}

def sizes as list of int init [3, 18, 7, 42];
io.printf("%a\n", lists.filter($sizes, atLeast(10)));
```

```text
[18, 42]
```

- An anonymous function wherever an expression may stand
- It copies the enclosing locals its body reads, when it is evaluated
- The copies are read-only in the body; globals are read live

<!-- notes:
Until now a callback had to be a top-level function, and a setting it needed had
to be a global. atLeast returns a function that carries its own limit. The
capture is a copy, in line with value semantics: a later change to the local
does not reach the literal, so there is no shared state between two of them.
language.j has this program.
-->

---

## New: struct field defaults

```jennifer excerpt
def struct Retry {
    tries as int init 3,
    pauseMs as int init 200,
    onFail as func(string) init null
};

def quick as Retry init Retry{pauseMs: 50};
def usual as Retry;
```

- A literal may leave a field with a default out
- `def x as T;` takes the defaults too; an explicit `0` stays 0
- The default is a constant, checked when the program loads
- Lint's L113 reports a missing field only when it has no default

<!-- notes:
Options structs used to need a constructor function or a rule that zero means
the default. Now the struct says what its defaults are, and jennifer doc and the
editor's hover show them. The rule for 0 matters: tries set to 0 is a choice, not
a request for the default. Enum variant fields can have defaults as well.
-->

---

## New: optional options, optional callbacks

```jennifer excerpt
func plan(name as string, opts? as Retry) as string {
    if ($opts.onFail != null) {
        $opts.onFail($name);
    }
    return "{$name}: {$opts.tries} tries, {$opts.pauseMs} ms apart";
}
```

```text
backup: 3 tries, 200 ms apart
upload: 5 tries, 200 ms apart
```

- `opts?` is the last parameter and a struct; left out, it is `Retry{}`
- `null` fits a func type and nothing else
- Lint L125: a call through a func that may be `null`, without a test

<!-- notes:
The two lines come from plan("backup") and plan("upload", Retry{tries: 5}). There
is one optional parameter, always last and always a struct, so a call never
depends on counting positions. If you forget the null test, lint warns, and at
run time the error names the field: $opts.onFail is null, no function was
assigned.
-->

---

## New: `for` over a channel

```jennifer excerpt
def feeder as task of null init spawn {
    defer channel.close($ch);
    for (def i in 1..5) {
        channel.send($ch, $i * $i);
    }
};
def sum as int init 0;
for (def v in $ch) {
    $sum = $sum + $v;
}
```

- The loop ends when the channel is closed and drained; it replaces `while`
  with a `try` around `channel.recv`
- `break` leaves the channel open; a `"closed"` from the body still propagates

<!-- notes:
The old idiom caught the closed error to leave the loop, and it also swallowed a
closed error thrown by the work inside. The loop form tells the two apart. The
program in language.j prints sum 30: the range 1..5 leaves out 5, so the squares
are 1, 4, 9 and 16. Lint knows the type of v from the channel.
-->

---

## Deprecated: one name per operation

| Old, gone in 0.32.0 | Use |
| --- | --- |
| `json.decodeWith($s, $o)` and 36 more builtins | `json.decode($s, $o)` |
| `csv.parseDialect($s, $d)` | `csv.parse($s, $d)` |
| `net.startTLSWith`, `net.connectTLS` | `net.startTLS(conn, opts?)`, `connect` with `tls: true` |
| `serial.open(path, baud)`, `openWith` | `serial.open(path, serial.Options?)` |
| `plot.defaults()`, `barcode.defaults()` | `plot.Options{}`, `barcode.Options{}` |
| `orm.notNull`, `unique`, `withDefault` | `orm.ColumnOptions` in `column` |
| `webapi.install(api, app, guard)` | `webapi.attach(app, api)` |

A parameter that shares a global's name is deprecated as well.

<!-- notes:
Functions with tuning options had a second name because a parameter could not be
optional. Now they take the struct as an optional last argument, in 37 builtins
and 38 module functions. The old names work throughout 0.31 and lint reports
each use as L301. The parameter rule closes the last gap in no-shadowing.
-->

---

## Deprecated: order and units

| Old, gone in 0.32.0 | Use |
| --- | --- |
| `webhook.stripeVerify(secret, body, sig, ...)` | `verifyStripe(body, sig, secret, ...)` |
| `plot.save(svg, path)` | `plot.writeFile(path, svg)` |
| `mqtt.publishRetain`, `publishQos1` | `publish` with `PublishOptions{retain, qos}` |
| `jwt.verifyLeeway` | `jwt.verify` with `Policy{leewaySec}` |
| `acme.pollAuthorization` | `waitAuthorization` with `PollOptions` |
| `ratelimit.Limiter.window`, `CookieOptions.maxAge` | `windowSec`, `maxAgeSec` |

- What a call works on comes first, the options struct last
- A field holding a duration names its unit
- Setting an old and a new field to different values throws

<!-- notes:
These modules had grown their own argument orders. The Stripe one is the
riskiest: secret, body and signature are all strings, so a swapped pair
compiles and simply never verifies. The names changed with the order, so an old
call cannot be read as a new one. The table is a selection; the release notes
list them all.
-->

---

## `jennifer fix` rewrites them

```text
$ jennifer fix -w old.j
fixed old.j (6 rewrites)
```

```text
-func total(text as string) as int {
+func total(textArg as string) as int {
-    for (def row in csv.parseDialect($text, csv.dialect(";"))) {
+    for (def row in csv.parse($textArg, csv.dialect(";"))) {
-plot.save(plot.chart([$line], $po), "tea.svg");
+plot.writeFile("tea.svg", plot.chart([$line], $po));
```

- Without `-w`: a diff; it lists what it cannot rewrite safely
- It raises the version pragma to `>=0.31.0` when a new form needs it

<!-- notes:
The hunks are from the real diff of the program in upgrade.md, which runs with the
same output before and after. Arguments are reordered, not just renamed. A
webapi.install call is rewritten only where the guard does nothing but call
webapi.guard; every other call is listed with its position, for you to decide.
-->

---

## Breaking: files and credentials

```text
dotenv: fs.readSecretBytes: shop.env has group or other permissions
(mode 0644); run chmod 600 shop.env; or read it anyway with
dotenv.Options{allowInsecureFiles: true}

redis: refusing to send AUTH credentials over an unencrypted connection
(security None); use Tls, or set allowInsecureAuth to force
```

- `dotenv`: a `.env` must be 0600; `oauth.load` asks the same of token files
- `redis`, `amqp`, `mqtt`, `zmq`: no password over plaintext to another host
- `rest`: no `Authorization` or `Cookie` over `http://` to another host
- Loopback needs no opt-in; lint L124 lists every opt-out a program sets

<!-- notes:
This is the change most programs will meet first, because git checks files out as
0644. The fix is chmod 600, in the deployment as well. The network rule is the one
smtp, imap and ldap already had. The error texts are real, wrapped here;
refused.j produces them without any server, since the refusal comes before the
connection.
-->

---

## Breaking: wrong input is an error

| Module | Refused now |
| --- | --- |
| `s3` | `.` and `..` segments in a key; `s3.get` past 64 MiB (`"limit"`) |
| `cron`, `semver` | `*/60` minutes; an empty clause (`^1 \|\|`) |
| `label`, `plot`, `pdf` | sizes out of range, `xLog` on bars, a glyph the font lacks |
| `rst` | content under `image`, repeated options |
| `tengine` | an undefined variable, a wrong `printf` argument count |
| `validate.url` | characters outside RFC 3986, a second `@` |
| `decimal.from`, `redis` | `"1e10001"`; a reply over 1,048,576 values (`"limit"`) |

- A `timeoutMs` of 0 on a client handle is the module's default, not "no limit"
- Every `http` error is an `http.HttpError` (`status`, `headers`, `body`): a
  parameter typed `Error` no longer takes one

<!-- notes:
All of these used to give a result: the wrong one, or a silent guess. A cron step
of 60 ran as 0, and a label printed at a clamped size. The table shows examples
from a longer list, the section "Breaking changes" of the release notes.
For no deadline at all, set timeoutMs to math.MAX_INT, which is the same value
everywhere now. A helper that takes a caught http error needs the type
http.HttpError; its kind is still "http", so a test on the kind works as before.
-->

---

## Reworked: one `orm` schema, two servers

```jennifer excerpt
$s = orm.column($s, "isbn", orm.ColumnKind.String,
    orm.ColumnOptions{maxLength: 13, unique: true, exact: true});
$s = orm.column($s, "added", orm.ColumnKind.Time,
    orm.ColumnOptions{notNull: true, defaultNow: true});
```

```text
"isbn" VARCHAR(13) COLLATE "C" UNIQUE
`isbn` VARCHAR(13) CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_bin UNIQUE
```

- `ColumnOptions`: length, default, foreign key, exact comparison
- New: `ColumnKind.Time`, `alterColumn`, `countRows`, joins on several columns
- Both servers return the same values for `Bool`, `Bytes` and `Time`
- Tested against MySQL™ 8.4, MariaDB™ 11 and PostgreSQL™ 17 in CI

<!-- notes:
The same schema now means the same thing on MySQL, MariaDB and PostgreSQL. The two
output lines are the isbn column from orm.j, which prints the statements and
connects to nothing. exact compares by code point: without it, MySQL's default
collation treats upper and lower case as equal, and PostgreSQL does not.
-->

---

## Breaking: `orm` and `sqlmigrate`

- Every identifier is quoted; on MySQL a key, unique or indexed `String` needs
  `maxLength`
- `Bool` is `"true"` / `"false"` on both servers; `Bytes` is base64 in records
- The dialect moved behind the names: `dropTable(table, dialect, opts?)`
- Relations take the target's `Schema`; `find` returns `{}` for no row
- A `where` value on a joined column needs `JoinOptions.schema`
- `sqlmigrate` records a SHA-256 per migration and refuses one that changed or
  is missing from the list
- New: `Migration.run`, a data step in the same transaction

<!-- notes:
If you use the orm, plan time for this one: signatures changed in place, so
jennifer fix cannot do it all and lint will show you the arity errors. Existing
tables keep their column types. The sqlmigrate check catches the edit to an
already applied migration that makes two databases drift apart. An older tracking
table gets its checksum column on the next run.
-->

---

## New: handlers that carry their settings

```jennifer excerpt
func listing(items as list of string) as func(web.Context) {
    return func(ctx as web.Context) {
        webapi.sendJson($ctx, 200, json.list($items));
    };
}

$api = webapi.get($api, "/teas", listing(["assam", "sencha"]),
    webapi.Spec{summary: "teas"});
def app as web.App init webapi.attach(web.new(), $api);
```

```text
/v1/teas 200 ["assam","sencha"]
```

- `web` routes and hooks and `args.dispatch` take literals
- `webapi.attach` builds the guard itself

<!-- notes:
listing is a factory: two routes use the same handler code with different data,
without a global. In a real program the argument is a database handle or a path.
webapi.attach registers the API's routes with its guard, a function you had to
write by hand before. api.j starts the server on a free loopback port, asks it
twice and stops.
-->

---

## New: `plot.gantt`

![A Gantt chart with two sections, progress bars, arrows and a milestone](gantt.png)

- Sections, progress, `after` links and milestones, as SVG
- An unknown id or a cycle of links throws `"value"`

<!-- notes:
Each task is a plot.Task with a start and an end in Unix seconds, the part that is
done, and the ids it waits for. The darker part of a bar is the progress, the
diamond is a milestone. The chart is SVG like every other plot; the picture here is
that SVG converted to PNG for the slide. gantt.j draws exactly this plan.
-->

---

## New in the libraries

| Call | Result |
| --- | --- |
| `maps.get($stock, "rice", 0)` | the value, or `0` when the key is absent |
| `lists.runs([1, 1, 2, 3, 3, 3])` | `[[1, 1], [2], [3, 3, 3]]` |
| `math.powInt(3, 39)` | `4052555153018976267`, exact; `3^40` throws |
| `strings.normalize("nfc", $s)` | Unicode NFC, NFD, NFKC or NFKD |
| `os.listEnv("SHOP_")` | `[SHOP_HOST, SHOP_PORT]` |
| `kv.update($shop, $keys, $fn)` | several keys read and written in one step |

- `os.SpawnOptions.input`: bytes for a child's stdin
- `dotenv.resolveFiles`: `NAME_FILE` secrets, as Docker™ Compose passes them
- `redis.commandBytes`, `mime.parseBytes`: data that is not UTF-8
- `json` keeps a number's digits: `5.40` is written back as `5.40`, was `5.4`

<!-- notes:
Small things that programs kept writing by hand. normalize matters when you compare
names typed on different systems: an accented e can be one code point or two, and
the two are unequal until normalized. kv.update holds the store's lock while your
function runs, so a counter and the list it counts cannot disagree. libraries.j
prints these results.
-->

---

## New: `jennifer doc NAME`

```text
$ jennifer doc strings.normalize
strings.normalize(string, string) string

Returns the string in the Unicode normalization form ("nfc", "nfd",
"nfkc" or "nfkd"); a result over the string cap throws "limit".
```

- A builtin, a module symbol, or a whole library; a unique prefix is enough
- `JENNIFER.md`, the language reference, is generated: 70 KB, was 97 KB
- Lint: L122 to L125; L203 also reads included files
- `-h` / `--help` on every subcommand
- Each release carries `jennifer-vscode-<version>.vsix`, no npm needed

<!-- notes:
doc reads the symbols.json installed with the binary, so it answers for the version
you run, offline. JENNIFER.md now lists names with their traps and leaves the
signatures to jennifer doc; it is built from the same index, so it cannot fall
behind the code. The VS Code extension also works in Restricted Mode, except for
debugging.
-->

---

## Faster

```jennifer excerpt
func add(xs as list of int, i as int) as list of int { $xs[] = $i; return $xs; }
def nums as list of int init [];
for (def i in 0..20000) { $nums = add($nums, $i); }
```

| Workload | 0.30.0 | 0.31.0 |
| --- | --- | --- |
| The loop above, at top level | 11.5 s | 0.03 s |
| `markdown.write`, one paragraph of 400 sentences | 16 s | linear |
| `rst` ids for 8,000 equal titles | 27 s | 1.3 s |

- Reading, writing and testing map keys allocates nothing
- `bench/run.sh`: suite v5 reports the median time per operation

<!-- notes:
A function that takes a value and returns it changed was already cheap inside
functions; now it is at top level too, when nothing else can reach the global. The
first row was measured for this talk on one machine; the other rows come from the
release notes. Parsers also lost several quadratic cases that a crafted document
could trigger.
-->

---

## Fixed: connections

- `amqp`, `websocket`, `zmq`, `imap`, `pop`, `smtp`, `ldap`: a call that fails
  in the middle of a reply closes the connection
- `redis`, `memcache`, `amqp`, `mqtt`, `zmq`: a write times out when the peer
  stops reading
- `amqp.cancelConsume` returns the deliveries still in flight
- `http`: an answer sent before the upload finished is returned; a dead idle
  connection is replaced
- `sql.begin`, `commit`, `rollback` end with the query timeout
- `smtp`: the server has 10 minutes to accept a message, was 30 s

<!-- notes:
The first line is the serious one. After a timeout in the middle of a reply, the
next call used to read the rest of the old one as its own answer, so amqp.get could
return another queue's message. Now such a connection is closed, and your code
sees an error and reconnects. cancelConsume returns a list: with manual
acknowledgement, nack those deliveries or handle them.
-->

---

## Fixed: limits

- `yaml.decode` counts the text that aliases repeat; `toml.decode` memory no
  longer grows with key length times lines
- `images.decode` refuses a JPEG with over 100 scans; `crypto` refuses scrypt
  parameters over 64 MiB
- `json`, `toml`, `yaml`, `xml` encode at most 256 MiB
- `mime.parse`: 10,000 parts; `csv.fromJson`: 10,000,000 fields
- `soap.parseWsdl`, `doctree` contents and `rst` expansions are capped before
  they are built

Each throws an error of kind `"limit"`.

<!-- notes:
These are for programs that read what strangers send. A small input could make the
interpreter use far more memory than its size suggests; the caps stop
that early. jennifer-tiny has lower limits for some of them.
Catch the kind, never the message, and treat it as the sender's fault, for example
with a 413 answer.
-->

---

## Upgrading a program or a deck

1. Run `jennifer lint`: `L301` is deprecated, `L109` a changed signature
2. Run `jennifer fix -w`, then review the diff and the calls it lists
3. `chmod 600` every `.env` and token file, on the servers too
4. Use TLS for `redis`, `amqp`, `mqtt` and `rest`, or set the opt-in
5. With `orm`: add `maxLength`, check `Bool` and `Bytes` values
6. Give `math.MAX_INT` where a `timeoutMs` of 0 meant no deadline
7. Raise the version floor to `>=0.31.0` once you use the new forms

<!-- notes:
Steps one and two are mechanical. Steps three and four are what stops a deployment,
so try them on a staging machine first: the program starts, then refuses its .env
or its broker. The orm step needs a test run against a real database. You have
until 0.32.0 for the deprecated names, but the rewrite is cheap now.
-->

---

## Read more

- Changes: the [Jennifer 0.31.0 release notes](https://github.com/jennifer-language/jennifer/releases/tag/0.31.0)
- Milestone M32: [milestones.md](https://github.com/jennifer-language/jennifer/blob/main/docs/milestones.md)
- Documentation: [docs.jennifer-lang.dev](https://docs.jennifer-lang.dev/)
- The previous release: [Jennifer 0.30](https://academy.jennifer-lang.dev/talks/mplx/release-0-30/)

Based on Jennifer 0.31.0, December 2026.

<!-- notes:
The release notes have the complete list, the breaking changes first. This
talk picked what most programs meet. It describes 0.31.0 and is not updated for
later releases: each release gets its own talk, so read them in order when you
skip a version, starting with the 0.27 talk.
-->
