# Claude Code Docker Sandbox

This directory provides a secure, sandboxed Docker environment for running Claude Code with network restrictions and isolation. It's designed for consumers who want to use Claude Code safely without compromising their host system.

## What This Provides

### Security Features
- **Network firewall**: Restricts outbound connections to only approved domains (GitHub, npm, Anthropic API, VS Code marketplace, etc.)
- **Container isolation**: Claude Code runs in a contained environment separate from your host system
- **Persistent configuration**: Your Claude config and command history are preserved across sessions
- **Read-only workspace mounting**: Your project files are mounted but the container can't access other parts of your filesystem

### Pre-installed Tools
- Claude Code (latest version from npm)
- Node.js 20
- Git with delta for better diffs
- Development tools: zsh, fzf, nano, vim, jq
- GitHub CLI (gh)

## Prerequisites

### Required
- [Docker](https://docs.docker.com/get-docker/) installed and running
- Bash shell (for the startup script)

### Optional
- [VS Code](https://code.visualstudio.com/) with [Dev Containers extension](https://marketplace.visualstudio.com/items?itemName=ms-vscode-remote.remote-containers) for VS Code integration

## Usage Options

### Option 1: Using the Bash Script (Recommended)

The easiest way to get started is with the provided bash script:

```bash
# Run in current directory
./run-claude-sandbox.sh

# Run with specific workspace
./run-claude-sandbox.sh /path/to/your/project
```

The script will:
1. Build the Docker image (first time only)
2. Create persistent volumes for your config and history
3. Start the sandboxed environment
4. Mount your workspace at `/workspace`

### Option 2: Using VS Code Dev Containers

If you prefer VS Code integration:

1. Copy the entire `consumer-docker-setup` directory to your project root
2. Open your project in VS Code
3. Use Command Palette (`Cmd+Shift+P` / `Ctrl+Shift+P`)
4. Select "Dev Containers: Reopen in Container"

VS Code will build and start the container automatically.

### Option 3: Manual Docker Commands

For advanced users who want full control:

```bash
# Build the image
docker build -t claude-code-sandbox .devcontainer/

# Create volumes
docker volume create claude-code-consumer-bashhistory
docker volume create claude-code-consumer-config

# Run the container
docker run -it --rm \
  --cap-add=NET_ADMIN \
  --cap-add=NET_RAW \
  -v "$(pwd):/workspace" \
  -v "claude-code-consumer-bashhistory:/commandhistory" \
  -v "claude-code-consumer-config:/home/node/.claude" \
  -w /workspace \
  claude-code-sandbox zsh
```

## First Time Setup

When you first run the sandbox:

1. **Configure Claude**: Run `claude config` to set up your API key
2. **Test the connection**: Try `claude "Hello, world!"` to verify everything works
3. **Verify network restrictions**: The firewall should prevent access to most external sites while allowing necessary services

## Network Restrictions

The sandbox includes a firewall that only allows connections to:

- **GitHub**: API and git operations
- **npm registry**: Package installations
- **Anthropic API**: Claude Code functionality
- **VS Code services**: Extensions and updates
- **DNS resolution**: For domain lookups
- **Local network**: Communication with the Docker host

All other outbound connections are blocked for security.

## File Structure

```
consumer-docker-setup/
├── .devcontainer/
│   ├── devcontainer.json    # VS Code Dev Container configuration
│   ├── Dockerfile          # Container image definition
│   └── init-firewall.sh    # Network firewall setup script
├── run-claude-sandbox.sh   # Bash script to run the sandbox
└── README.md              # This file
```

## Persistent Data

Two Docker volumes preserve data between sessions:

- `claude-code-consumer-bashhistory`: Command history
- `claude-code-consumer-config`: Claude configuration and cache

## Troubleshooting

### Docker Build Issues
```bash
# Clean build (removes cached layers)
docker build --no-cache -t claude-code-sandbox .devcontainer/
```

### Network Issues
```bash
# Check if required domains are accessible from within container
docker run -it --rm --cap-add=NET_ADMIN --cap-add=NET_RAW claude-code-sandbox bash
# Inside container:
curl https://api.anthropic.com/v1/messages  # Should work
curl https://example.com  # Should be blocked
```

### Permission Issues
```bash
# Reset volume permissions
docker volume rm claude-code-consumer-bashhistory claude-code-consumer-config
```

### Container Won't Start
- Ensure Docker is running: `docker info`
- Check for port conflicts: `docker ps`
- Verify file permissions: `ls -la run-claude-sandbox.sh`

## Security Considerations

### What's Protected
- Host filesystem (only workspace directory is accessible)
- Network access (restricted to approved domains)
- System resources (container limits apply)

### What's NOT Protected
- Files within your workspace (Claude Code has full access)
- Secrets in environment variables (don't pass sensitive data)
- Container escape vulnerabilities (keep Docker updated)

### Best Practices
- Only mount directories you want Claude Code to access
- Don't store sensitive credentials in your workspace
- Regularly update the Docker image to get security patches
- Monitor container resource usage for suspicious activity

## Customization

### Adding Allowed Domains
Edit `.devcontainer/init-firewall.sh` and add domains to the list around line 67.

### Changing Claude Code Version
Edit `.devcontainer/devcontainer.json` and modify the `CLAUDE_CODE_VERSION` build arg.

### Additional Tools
Add packages to the `RUN apt-get install` command in `.devcontainer/Dockerfile`.

## Contributing

This setup is part of the Claude Code project. For issues or improvements, please visit the [main repository](https://github.com/anthropics/claude-code).

## License

This Docker setup follows the same license as the Claude Code project.