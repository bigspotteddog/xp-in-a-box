# Optional. Docker isn't required: any machine with Node, Git, the GitHub CLI and
# Claude Code works. A container is just an easy way to give the agent a machine
# of its own that holds nothing else.
FROM node:22-bookworm

RUN apt-get update \
 && apt-get install -y --no-install-recommends git curl ca-certificates gh \
 && rm -rf /var/lib/apt/lists/*

RUN npm install -g @anthropic-ai/claude-code

# Run as a normal user, not root.
RUN useradd -m agent
USER agent
WORKDIR /home/agent/work

CMD ["bash"]
