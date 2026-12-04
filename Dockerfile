# Optional. Docker isn't required: any disposable machine works. This image has
# only Claude Code on it, on purpose. Ticket 0 has the agent install everything
# else the application needs (JDK, Node, PostgreSQL, the GitHub CLI).
FROM ubuntu:24.04

RUN apt-get update \
 && apt-get install -y --no-install-recommends ca-certificates curl git sudo \
 && rm -rf /var/lib/apt/lists/*

# A normal user who may install packages, because setting up the environment is the agent's first ticket.
RUN useradd -m -s /bin/bash agent && echo 'agent ALL=(ALL) NOPASSWD:ALL' > /etc/sudoers.d/agent
USER agent
WORKDIR /home/agent

# Claude Code's native installer (no Node needed). Check the current install command in the Claude Code docs.
RUN curl -fsSL https://claude.ai/install.sh | bash
ENV PATH="/home/agent/.local/bin:${PATH}"

CMD ["bash"]
