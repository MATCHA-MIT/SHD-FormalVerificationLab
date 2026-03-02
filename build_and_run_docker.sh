#!/bin/bash
set -e

git submodule update --init --recursive

if docker compose version >/dev/null 2>&1; then
    COMPOSE="docker compose"
elif docker-compose version >/dev/null 2>&1; then
    COMPOSE="docker-compose"
else
    echo "Error: neither 'docker compose' nor 'docker-compose' is available." >&2
    exit 1
fi

if [ "$(uname -m)" = "aarch64" ]; then
    SERVICE="dev-arm64"
else
    SERVICE="dev-amd64"
fi

echo "Using ${COMPOSE} and service ${SERVICE}"

${COMPOSE} pull $SERVICE || ${COMPOSE} build $SERVICE
${COMPOSE} run --rm $SERVICE
