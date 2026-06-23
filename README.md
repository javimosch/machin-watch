# machin-watch

A tiny **uptime monitor** written in **[machin](https://github.com/javimosch/machin)** (MFL). It polls a list of URLs on a per-watch interval and, on every **up↔down transition**, fires an alert through a [machin-notify](https://github.com/javimosch/machin-notify) hub (Discord/Telegram). Single native binary.

Part of [**awesome-machin**](https://github.com/javimosch/awesome-machin) — the machin ecosystem.

> **Agents:** [`SKILL.md`](SKILL.md) is a focused guide to running, configuring, and deploying the monitor.

## Why it exists

The north star is "build real things, let usage drive features." machin-watch is the piece that closes the loop on the ecosystem you can already run: deploy [machin-meet](https://github.com/javimosch/machin-meet), get booking alerts via [machin-notify](https://github.com/javimosch/machin-notify) — and now **watch it all stays up**, with the same hub delivering the down/up alerts. It composes existing builtins (`http_get` for status/err, SQLite for the watch list + state, `sleep` for the loop, raw sockets for the hub) — **no new machin builtins needed**.

## Build

Needs the `machin` compiler, a C compiler, and `libsqlite3` (links OpenSSL for the outbound HTTPS).

```bash
./build.sh            # → ./machin-watch
```

## Use

```bash
machin-watch add https://example.com --name site --every 60s --channel alerts
machin-watch add https://api.example.com/health --every 30s
machin-watch list
machin-watch check       # one-shot check of every watch (prints state)
machin-watch daemon      # run the monitor loop
machin-watch remove site
```

A watch is **up** on `2xx`/`3xx`, **down** on `4xx`/`5xx` or a transport error
(`dns`/`connect`/`tls`). State is persisted in SQLite, so transitions survive
restarts. The first check of a new watch alerts only if it's already **down**.

```
$ machin-watch check
dead     https://nope.invalid  -> down (error: dns)
example  https://example.com   -> up (status 200)
```

## Alerts

Alerts go through a running [machin-notify](https://github.com/javimosch/machin-notify) hub — set the token and (optionally) a default channel:

```bash
WATCH_NOTIFY_TOKEN=<hub-token> WATCH_NOTIFY_CHANNEL=alerts machin-watch daemon
```

- `🔴 DOWN — site (url)\nstatus 503` / `…\nerror: connect`
- `🟢 UP — site (url) recovered after 2m`

Alerts fire **only on a state change**, never on every poll. A per-watch
`--channel` overrides `WATCH_NOTIFY_CHANNEL`.

## Configuration (environment)

| var | default | meaning |
|-----|---------|---------|
| `WATCH_DB` | `watch.db` | SQLite file (watch list + state) |
| `WATCH_NOTIFY_TOKEN` | — | machin-notify app token (alerts disabled if unset) |
| `WATCH_NOTIFY_CHANNEL` | — | default notify channel (per-watch `--channel` overrides) |
| `WATCH_NOTIFY_ADDR` | `127.0.0.1:48090` | machin-notify daemon address |

`--every` accepts `30s` / `5m` / `1h` / `2d` (or a bare number = seconds). The
daemon wakes every 5 s and checks whichever watches are due.

## Deploy

Run the daemon under systemd (`Restart=always`), with `WATCH_DB` an absolute path
and the notify env set. Point it at your machin-notify hub and you get a
self-hosted status monitor in one small binary.

## Limitations

- **HTTPS only.** `http_get` is TLS-only, so watch `https://` URLs — a plain
  `http://` watch always reads as down (`error: scheme`). (This is the gap
  machin-watch surfaced; plain-HTTP support belongs in machin's HTTP client.)
- Checks run **sequentially**; a wall of slow/timed-out watches lengthens a cycle
  (each request has a ~5 s timeout). Fine for a handful; concurrency is a natural
  next step (goroutines + a channel, like [machin-pool](https://github.com/javimosch/machin-pool)).

## Layout

```
machin-watch/
├── watch.src     # the monitor (MFL)
├── build.sh
└── README.md
```
