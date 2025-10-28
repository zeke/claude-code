#!/bin/bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
IMAGE_NAME="claude-code-sandbox"
CONTAINER_NAME="claude-code-sandbox-$(date +%s)"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

print_info() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

print_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

print_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

cleanup() {
    print_info "Cleaning up..."
    docker stop "$CONTAINER_NAME" 2>/dev/null || true
    docker rm "$CONTAINER_NAME" 2>/dev/null || true
}

# Set trap for cleanup on exit
trap cleanup EXIT

# Check if Docker is running
if ! docker info > /dev/null 2>&1; then
    print_error "Docker is not running. Please start Docker and try again."
    exit 1
fi

# Build the Docker image
print_info "Building Claude Code Sandbox Docker image..."
if docker build -t "$IMAGE_NAME" "$SCRIPT_DIR/.devcontainer"; then
    print_success "Docker image built successfully"
else
    print_error "Failed to build Docker image"
    exit 1
fi

# Determine workspace directory
if [ $# -eq 0 ]; then
    WORKSPACE_DIR="$(pwd)"
    print_info "No workspace specified, using current directory: $WORKSPACE_DIR"
else
    WORKSPACE_DIR="$(realpath "$1")"
    if [ ! -d "$WORKSPACE_DIR" ]; then
        print_error "Specified workspace directory does not exist: $1"
        exit 1
    fi
    print_info "Using workspace directory: $WORKSPACE_DIR"
fi

# Create volumes if they don't exist
print_info "Creating persistent volumes for bash history and Claude config..."
docker volume create "claude-code-consumer-bashhistory" > /dev/null 2>&1 || true
docker volume create "claude-code-consumer-config" > /dev/null 2>&1 || true

# Run the container
print_info "Starting Claude Code Sandbox container..."
print_warning "This container has network restrictions - it can only access approved domains"
print_info "Container name: $CONTAINER_NAME"

if docker run -it --rm \
    --name "$CONTAINER_NAME" \
    --cap-add=NET_ADMIN \
    --cap-add=NET_RAW \
    -v "$WORKSPACE_DIR:/workspace" \
    -v "claude-code-consumer-bashhistory:/commandhistory" \
    -v "claude-code-consumer-config:/home/node/.claude" \
    -w /workspace \
    -e "NODE_OPTIONS=--max-old-space-size=4096" \
    -e "CLAUDE_CONFIG_DIR=/home/node/.claude" \
    -e "POWERLEVEL9K_DISABLE_GITSTATUS=true" \
    "$IMAGE_NAME" \
    zsh; then
    print_success "Claude Code Sandbox session completed"
else
    print_error "Error running Claude Code Sandbox"
    exit 1
fi