---
title: Install
description: "Build and install calctl on macOS."
---

## Requirements

- macOS 14+ (Sonoma or later)
- Swift 6.0+ toolchain (Xcode 16 or later)
- Full Calendar access for the terminal app that runs `calctl`

## From source

```bash
git clone https://github.com/jdharmon/calctl.git
cd calctl
make build
```

The release binary lands at `./bin/calctl`, codesigned ad-hoc with the identifier `com.jdharmon.calctl`. Copy it somewhere on your `PATH`:

```bash
cp bin/calctl /usr/local/bin/calctl
```

Codesigning matters: macOS ties Calendar permission to the binary's identity, so an unsigned or re-signed binary can lose access and re-prompt.

## Verify

```bash
calctl --version
calctl status
```

If `status` reports anything other than `Full access`, see [Permissions](permissions.md).

## Install as an agent skill

The repo root ships a `SKILL.md` describing the command model, date rules, recurrence spans, and permission checks an agent should follow. Install it globally with the openclaw CLI, pointing at your checkout:

```bash
openclaw skills install --global --as apple-calendar ~/src/calctl
```

The skill shells out to `calctl`, so put the binary on your `PATH` before installing it. Then confirm both halves work:

```bash
calctl status
```

## Shell completion

```bash
calctl completion zsh > /usr/local/share/zsh/site-functions/_calctl
calctl completion bash > /usr/local/etc/bash_completion.d/calctl
```

## Development

```bash
make calctl ARGS="status"   # clean build + run the debug binary
make test                   # swift test with coverage enabled
make check                  # lint + test + 90% coverage gate
make format                 # swift-format in place
```

`make lint` also needs `swiftlint` and `shellcheck`:

```bash
brew install swiftlint shellcheck
```
