# Changelog

## 0.2.0 - 2026-12-11

Install `pi-subagents` 0.26.3, pinned, so the sandbox has the `Agent` tool. The
wiki ingest writes its pages through two agents, and a closed sandbox cannot run
`pi install`, so the extension arrives with the image. It reaches no host of its
own.

## 0.1.0 - 2026-12-04

Initial image: Node 26, `pi` from npm, and `pi-ollama` for the host's model
server. `defaultProjectTrust` is baked into the agent directory so the mount's
project settings load without a prompt.
