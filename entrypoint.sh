#!/bin/sh
set -eu

export PORT="${PORT:-10000}"
export HOST="0.0.0.0"
export OPENAI_API_KEY="${OPENAI_API_KEY:-sk-local}"
export HF_TOKEN=""
export PUBLIC_VERSION="$(node -p "require('./package.json').version")"

if [ -n "${PUBLIC_ORIGIN:-}" ]; then
  export ORIGIN="${PUBLIC_ORIGIN%/}"
elif [ -n "${RENDER_EXTERNAL_URL:-}" ]; then
  export ORIGIN="${RENDER_EXTERNAL_URL%/}"
elif [ -n "${SPACE_HOST:-}" ]; then
  export ORIGIN="https://${SPACE_HOST}"
else
  export ORIGIN="http://localhost:${PORT}"
fi
export PUBLIC_ORIGIN="$ORIGIN"

if [ -z "${MONGODB_URL:-}" ] || echo "$MONGODB_URL" | grep -qE '127\.0\.0\.1|localhost'; then
  export MONGODB_URL="mongodb://127.0.0.1:27017"
  export NODE_OPTIONS="${NODE_OPTIONS:---max-old-space-size=220}"
  env -u OPENAI_API_KEY mongod \
    --bind_ip 127.0.0.1 \
    --dbpath /data/db \
    --wiredTigerCacheSizeGB 0.25 \
    --logpath /tmp/mongod.log \
    --fork --quiet

  # Wait briefly until MongoDB accepts connections
  for i in 1 2 3 4 5 6 7 8 9 10; do
    if node -e "require('net').connect(27017,'127.0.0.1').on('connect',()=>process.exit(0)).on('error',()=>process.exit(1))" 2>/dev/null; then
      break
    fi
    sleep 1
  done
else
  export NODE_OPTIONS="${NODE_OPTIONS:---max-old-space-size=384}"
fi

exec node --env-file=/app/.env --dns-result-order=ipv4first /app/server.js
