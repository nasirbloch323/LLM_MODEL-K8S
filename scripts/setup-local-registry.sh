#!/bin/bash
# Setup local Docker registry for Kind

REG_NAME='kind-registry'
REG_PORT='5001'

# Create registry if not exists
if [ "$(docker inspect -f '{{.State.Running}}' "${REG_NAME}" 2>/dev/null || true)" != 'true' ]; then
  docker run \
    -d --restart=always -p "127.0.0.1:${REG_PORT}:5000" --network bridge --name "${REG_NAME}" \
    registry:2
fi

echo "✅ Local registry running at localhost:${REG_PORT}"
