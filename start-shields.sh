#!/bin/sh
set -eu

# Translate the legacy redirect setting unless the upstream option was supplied.
if [ -z "${REDIRECT_URI:-}" ] && [ -n "${INFOSITE:-}" ]; then
    export REDIRECT_URI="$INFOSITE"
fi

# The old image used the string "null" as a placeholder for unset credentials.
if [ "${GH_CLIENT_ID:-}" = null ]; then
    unset GH_CLIENT_ID
fi
if [ "${GH_CLIENT_SECRET:-}" = null ]; then
    unset GH_CLIENT_SECRET
fi

NODE_VERSION=$(node --version)
export NODE_VERSION="${NODE_VERSION#v}"

exec node server "$@"
