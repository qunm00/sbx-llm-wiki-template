# sbx-llm-wiki-template

An image for running the [`pi`](https://github.com/earendil-works/pi) agent
inside a [Docker Sandbox](https://docs.docker.com/ai/sandboxes/) (`sbx`), with a
model served by Ollama on the sandbox host and nothing else.

Built on Docker's `docker/sandbox-templates:shell-docker` base.

## What's included

- Node.js 26 (Active LTS since October 2026), from the NodeSource `setup_26.x`
  script
- `pi`, installed globally with npm
- [`pi-ollama`](https://github.com/CaptCanadaMan/pi-ollama), which reads
  `OLLAMA_HOST` and registers the models on that server

## What is deliberately left out

The coding template installs Context7, Plannotator, `pi-continual-learning`,
`pi-skills`, and superpowers. None of them are here. Each one is another process
that reaches the network, and this sandbox is meant to reach exactly one host:
the Ollama server on the Mac.

## Agent settings in the image

`~/.pi/agent/settings.json` sets `defaultProjectTrust` to `always`. Pi reads a
project's `.pi/settings.json` only after the project is trusted, and a project
setting is how this sandbox pins the local model. Without the trust setting, a
fresh sandbox would ask, then run with no default provider. The setting can
only live in the agent directory, so it is baked here rather than in the mount.

## Platforms

Published as `linux/arm64` only: the sandbox host is the Mac. Add
`linux/amd64` only if that changes:

```bash
PLATFORMS=linux/amd64,linux/arm64 ./rebuild.sh
```

Single-arch publishing needs no binfmt handlers.

## Build, verify, publish

```bash
docker build -t sbx-llm-wiki-template:local .
docker run --rm sbx-llm-wiki-template:local sh -c 'node --version && pi --version'
docker run --rm sbx-llm-wiki-template:local cat /home/agent/.pi/agent/settings.json
./rebuild.sh
```

The second command must print `v26.` and a pi version. The third must show
`defaultProjectTrust` and a `packages` list holding `pi-ollama` and nothing
else.

`./rebuild.sh` builds, checks `pi --version`, scans for critical and high CVEs
with Docker Scout, pushes, and then confirms the published tag carries
`linux/arm64`. It pushes to Docker Hub as `nmiquan/sbx-llm-wiki-template`,
tagged by build date, plus a rolling `latest`. Run `docker login` first.

## Using this template

The image is meant to be referenced from a kit, not run standalone. See
[`sbx-llm-wiki-kit`](https://github.com/qunm00/sbx-llm-wiki-kit) for the
`spec.yaml` that wires it up with the network policy, the environment, and the
launcher.
