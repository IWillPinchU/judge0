#!/usr/bin/env bash
set -e

repo_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
compilers_dir="$repo_dir/../compilers"
image="iwillpinchu/judge0-four:master-local"

echo "Building the four-language compiler image..."
docker build -t judge0-compilers-four:latest -f "$compilers_dir/Dockerfile.four-languages" "$compilers_dir"

echo "Building the Judge0 application image..."
docker build --target production --build-arg COMPILER_IMAGE=judge0-compilers-four:latest -t "$image" "$repo_dir"

echo "Starting Judge0 on http://localhost:2358..."
JUDGE0_IMAGE="$image" docker compose -f "$repo_dir/docker-compose.yml" up -d
