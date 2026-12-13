# Changelog

## 0.3.0 - 2026-12-13

The image installs `simple-english` 2.1.2 from pinned tag `v2.1.2` into
`~/.pi/agent/skills/simple-english`, with its `LICENSE` and `references/`. It is
a copy and not a package: `pi-subagents` preloads a named skill from
`~/.pi/agent/skills`, and it never reads a package's `skills/` folder, so an
`pi install` alone would leave the two ingest writers with no rules. `git` joins
the apt packages, for the clone.

## 0.2.0 - 2026-12-11

Install `pi-subagents` 0.26.3, pinned, so the sandbox has the `Agent` tool. The
wiki ingest writes its pages through two agents, and a closed sandbox cannot run
`pi install`, so the extension arrives with the image. It reaches no host of its
own.

## 0.1.0 - 2026-12-04

Initial image: Node 26, `pi` from npm, and `pi-ollama` for the host's model
server. `defaultProjectTrust` is baked into the agent directory so the mount's
project settings load without a prompt.
