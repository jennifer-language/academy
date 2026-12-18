# Writing plugins for Grimoire and Cantrip: the code

`grimoire-shout`, the skeleton preprocessor from the slides, for Jennifer
0.30.0 (it runs on 0.27.0 and later). It hands the text of every `shout` fence to `awk`, which upper-cases
it, and puts the output back as a `text` fence. It speaks the plugin contract
(api 1) without the plugin kit, so every step is in one file. It needs
the default `jennifer` binary (it starts a process) and `awk`; nothing else, no
network.

The two real plugins the talk walks through, `mermaid.j` and `katex.j`, ship
with Grimoire and Cantrip and live in the
[shared-plugins](https://github.com/jennifer-language/shared-plugins)
repository, with the plugin kit.

Run everything from this folder.

- `bin/grimoire-shout`: the launcher. It reads the request on stdin and exits
  with the module's status ("A skeleton: grimoire-shout"). Try it on the
  sample request: `bin/grimoire-shout < request.json`
- `src/shout.j`: the module: request and settings checks ("Check the request,
  then the settings"), the fence scanner ("Fences, the CommonMark way"), the
  program run with caps and a timeout ("Caps and a timeout"), and the reply:
  `reply` for a host that loads it in-process, `run` for the launcher.
- `src/shout_test.j`: eleven white-box tests, among them a refused api, unknown
  settings, the hosts' own keys, an unclosed fence, the size cap, the timeout
  and an in-process reply
  ("Testing a plugin"). Run: `jennifer test src/shout_test.j`
- `tests/slow.sh`: a program that takes too long, for the timeout test.
- `request.json`: a request as Grimoire or Cantrip sends it, shortened
  ("The request, as Cantrip sent it").
- `book/`: a Grimoire book that loads the plugin as a module
  (`module = "../src/shout.j"`). Run: `cd book && grimoire build --pdf`
  (Grimoire 0.8.0 or later; the build says the plugin is outside the book,
  as it should).
- `deck/`: a Cantrip deck that loads it the same way. Run:
  `cd deck && cantrip build talk.md` (Cantrip 0.12.0 or later).

To run it as a program instead, drop the `module` line and put `bin/` on
`PATH`: `PATH="$PWD/../bin:$PATH" grimoire build --pdf`.

The `timeoutMs` setting in `book/grimoire.toml` and `deck/cantrip.toml` is in
milliseconds (default 10000, at most 60000); it is not `timeout`, which is
Grimoire's own limit on a program plugin, in seconds. `program` replaces `awk`
with another program that takes an awk script and a file.
