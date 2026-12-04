#!/bin/sh
set -e

# Substitute only $PORT and $VITE_API_BASE_URL so nginx's own $uri/$request_uri
# variables are untouched — same mechanism as rgmc-consignment-webapp.
envsubst '$PORT $VITE_API_BASE_URL' < /etc/nginx/nginx.conf.template > /etc/nginx/nginx.conf

# Stamp the served index.html with this Cloud Run revision's GCP_ENV (unset ->
# empty, and the app's footer falls back to "LOCAL") — only $GCP_ENV, so none
# of the page's own literal "$" text (if any) is touched.
envsubst '$GCP_ENV' < /usr/share/nginx/html/index.html > /tmp/index.html
mv /tmp/index.html /usr/share/nginx/html/index.html

# Validate the generated config before attempting to start
nginx -t

# exec replaces the shell so nginx becomes PID 1 and receives Cloud Run's SIGTERM
exec nginx -g 'daemon off;'
