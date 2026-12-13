# The sandbox host is the Mac, so rebuild.sh publishes linux/arm64 by default.
ARG TARGETPLATFORM
FROM docker/sandbox-templates:shell-docker

USER root

RUN curl -fsSL https://deb.nodesource.com/setup_26.x | bash - \
    && apt-get install -y nodejs git \
    && apt-get clean \
    && rm -rf /var/lib/apt/lists/*

USER agent
RUN mkdir -p "$HOME/.npm-global" \
    && npm config set prefix "$HOME/.npm-global" \
    && npm install -g --ignore-scripts @earendil-works/pi-coding-agent
ENV PATH="/home/agent/.npm-global/bin:${PATH}"

# Written before the install so `pi install` merges into this file. A project
# that is not trusted never loads .pi/settings.json, which would leave the
# sandbox with no default provider. The setting only works in the agent
# directory, so it cannot live in the mount.
RUN mkdir -p "$HOME/.pi/agent" && printf '%s\n' \
    '{' \
    '  "defaultProjectTrust": "always"' \
    '}' > "$HOME/.pi/agent/settings.json"

# pi-subagents gives the sandbox the Agent tool, so an ingest can write the wiki
# in subagents. Pinned: a closed sandbox cannot run `pi install`, so the image
# is the only place this extension can come from.
#
# pi-deepseek-search gives the agent `web_search` and `web_fetch`. It needs no
# key of its own: it reads DEEPSEEK_API_KEY, which the kit already binds to
# api.deepseek.com, the one host other than the Mac that this sandbox reaches.
RUN pi install npm:pi-ollama \
    && pi install npm:@tintinweb/pi-subagents@0.26.3 \
    && pi install npm:pi-deepseek-search@1.2.2

# The wiki follows the plain English skill the host agent already uses. The
# sandbox has no GitHub, so the skill must arrive with the image, and it goes
# in the user skills directory rather than a package: pi-subagents preloads a
# named skill from ~/.pi/agent/skills, and it does not read a package's
# skills/ folder.
ARG SIMPLE_ENGLISH_REF=v2.1.2
RUN git clone --depth 1 --branch "$SIMPLE_ENGLISH_REF" \
        https://github.com/AminBlg/SimpleEnglish /tmp/simple-english \
    && mkdir -p "$HOME/.pi/agent/skills" \
    && cp -r /tmp/simple-english/skills/simple-english \
             "$HOME/.pi/agent/skills/simple-english" \
    && cp /tmp/simple-english/LICENSE \
          "$HOME/.pi/agent/skills/simple-english/LICENSE" \
    && rm -rf /tmp/simple-english

USER agent
WORKDIR /workspace
