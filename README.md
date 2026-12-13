# sbx-llm-wiki-template

An image for running the [`pi`](https://github.com/earendil-works/pi) agent
inside a [Docker Sandbox](https://docs.docker.com/ai/sandboxes/) (`sbx`), for an
LLM-maintained wiki: a hosted model by default, with a model served by Ollama on
the sandbox host as the offline fallback.

Built on Docker's `docker/sandbox-templates:shell-docker` base.

## What's included

- Node.js 26 (Active LTS since October 2026), from the NodeSource `setup_26.x`
  script
- `pi`, installed globally with npm
- [`pi-ollama`](https://github.com/CaptCanadaMan/pi-ollama), which reads
  `OLLAMA_HOST` and registers the models on that server
- [`pi-subagents`](https://github.com/tintinweb/pi-subagents) 0.26.3, pinned,
  which provides the `Agent` tool and the custom agent types under
  `.pi/agents/`. A closed sandbox cannot run `pi install`, so the extension has
  to arrive with the image
- [`pi-deepseek-search`](https://github.com/bxff/pi-deepseek-search) 1.2.2,
  pinned, which provides `web_search` and `web_fetch` over DeepSeek's Search and
  Fetch APIs. It reaches no host of its own: it calls `api.deepseek.com` with
  `DEEPSEEK_API_KEY`, the key and the host the kit already uses for the model.
  Each successful call costs 0.75 USD per 1,000 requests, and the tool footer
  shows an estimate
- [`simple-english`](https://github.com/AminBlg/SimpleEnglish) 2.1.2, pinned,
  copied from upstream tag `v2.1.2` at build time into
  `~/.pi/agent/skills/simple-english`, with its `LICENSE`. It is a copy and
  not a package, because `pi-subagents` preloads a named skill from
  `~/.pi/agent/skills` and never reads a package's `skills/` folder. It reaches
  no host at run time

## What is deliberately left out

The coding template installs Context7, Plannotator, `pi-continual-learning`,
`pi-skills`, and superpowers. None of them are here. Each one is another process
that reaches the network, and this sandbox is meant to reach exactly the hosts
the kit allows: the model API and the Ollama server on the Mac.

`pi-subagents` is here because it reaches no host of its own: a subagent's model
call goes to the same Ollama server the parent uses, through the same provider.
It ships with no agent types of its own; the wiki's two live in the mounted
`seed/.pi/agents/`, so changing them needs no rebuild.

`pi-deepseek-search` is here for the same reason. It reaches the model host the
kit already allows, with the key the kit already stores, so it adds no host and
no secret to the sandbox policy.

A skill is markdown that reaches nothing, so the rule above does not keep it
out. `simple-english` is the one, and it arrives by clone at build time: the
closed sandbox has no GitHub, so it cannot be installed there later. Installing
it as a package as well would advertise the same name twice, which is why it is
a plain directory in the user skills folder and no line in `packages`.

## Agent settings in the image

`~/.pi/agent/settings.json` sets `defaultProjectTrust` to `always`. Pi reads a
project's `.pi/settings.json` only after the project is trusted, and a project
setting is how this sandbox pins the local model. Without the trust setting, a
fresh sandbox would ask, then run with no default provider. The setting can
only live in the agent directory, so it is baked here rather than in the mount.

## Builds run in CI

GitHub Actions builds and publishes the image, so the Mac does not hold the
build cache. `.github/workflows/rebuild-template.yml` runs on a push to `main`
that changes the Dockerfile, `rebuild.sh`, this README, or the workflow, on a
manual dispatch, and weekly on Monday at 00:00 UTC. The weekly run republishes
from the current base image, so a fix in the base layer does not wait for a
commit.

Two repository settings are required:

- Variable `DOCKERHUB_USERNAME`: the Docker Hub user name.
- Secret `DOCKERHUB_TOKEN`: an access token with write access to
  `nmiquan/sbx-llm-wiki-template`.

Each run publishes `latest` and a tag with the build date, so the tag list grows
by one tag a week. The workflow sets `PLATFORMS=linux/amd64,linux/arm64` and
calls `./rebuild.sh`, so a local run and a CI run do the same steps.

## Platforms

CI publishes `linux/amd64` and `linux/arm64`, so either host finds an image. A
local run publishes `linux/arm64` only, because the sandbox host is the Mac. Set
`PLATFORMS=linux/amd64,linux/arm64 ./rebuild.sh` to publish both locally, or
`PLATFORMS=linux/amd64` for one leg.

## Build, verify, publish (optional, local)

```bash
docker build -t sbx-llm-wiki-template:local .
docker run --rm sbx-llm-wiki-template:local sh -c 'node --version && pi --version'
docker run --rm sbx-llm-wiki-template:local cat /home/agent/.pi/agent/settings.json
docker run --rm sbx-llm-wiki-template:local ls /home/agent/.pi/agent/skills
./rebuild.sh
```

The second command must print `v26.` and a pi version. The third must show
`defaultProjectTrust` and a `packages` list holding `pi-ollama`,
`@tintinweb/pi-subagents@0.26.3`, and `pi-deepseek-search@1.2.2`, and no entry
for the skill. The fourth must print `simple-english`.

`./rebuild.sh` builds, checks `pi --version`, scans for critical and high CVEs
with Docker Scout, pushes, and then confirms the published index carries every
platform in `PLATFORMS`. It pushes to Docker Hub as
`nmiquan/sbx-llm-wiki-template`, tagged by build date, plus a rolling `latest`.
Run `docker login` first. This is the same script CI runs. Use it to check a
Dockerfile change, not to publish, unless CI is unavailable.

## Using this template

The image is meant to be referenced from a kit, not run standalone. See
[`sbx-llm-wiki-kit`](https://github.com/qunm00/sbx-llm-wiki-kit) for the
`spec.yaml` that wires it up with the network policy, the environment, and the
launcher.
