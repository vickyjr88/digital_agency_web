#!/bin/sh
# Fill in the API origin, then start nginx. Discovery files and crawler HTML
# are proxied there. A failed lookup falls back to the static files in public/.
set -eu
origin="${SEO_API_ORIGIN:-}"
if [ -z "$origin" ]; then
  origin="${VITE_API_URL:-}"
  origin="${origin%/}"
  origin="${origin%/api}"
fi
if [ -z "$origin" ]; then
  origin="http://backend:3000"
fi
sed "s|__SEO_API_ORIGIN__|${origin}|g" /etc/nginx/dexter.template.conf > /etc/nginx/conf.d/default.conf
exec nginx -g "daemon off;"
