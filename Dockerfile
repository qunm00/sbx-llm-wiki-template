# The sandbox host is the Mac, so rebuild.sh publishes linux/arm64 by default.
ARG TARGETPLATFORM
FROM docker/sandbox-templates:shell-docker

USER root

RUN curl -fsSL https://deb.nodesource.com/setup_26.x | bash - \
    && apt-get install -y nodejs \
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

RUN pi install npm:pi-ollama

USER agent
WORKDIR /workspace
