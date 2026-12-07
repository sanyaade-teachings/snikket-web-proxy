#!/bin/bash

export SNIKKET_DOMAIN_ASCII=$(idn2 "$SNIKKET_DOMAIN")

CERT_PATH="/snikket/letsencrypt/live/$SNIKKET_DOMAIN_ASCII/fullchain.pem"

PROTOS="${SNIKKET_TWEAK_WEB_PROXY_PROTOS:-http https}"

runtime=/run/snikket-proxy
mkdir -p "$runtime/sites-enabled"
rm -f "$runtime/sites-enabled/"*
cp /var/www/html/index.html "$runtime/index.html"
# s6 writes supervision state inside the scan directory.
for service in /etc/sv/*; do
	dir="$runtime/services/${service##*/}"
	mkdir -p "$dir"
	ln -sf "$service"/* "$dir/"
done

if test -f "$CERT_PATH"; then
	## Certs already exist - render and deploy configs
	/usr/local/bin/render-template.sh "/etc/nginx/templates/snikket-common" "/run/snikket-proxy/snikket-common.conf"
	for proto in $PROTOS; do
		/usr/local/bin/render-template.sh "/etc/nginx/templates/$proto" "/run/snikket-proxy/sites-enabled/$proto";
	done
else
	/usr/local/bin/render-template.sh "/etc/nginx/templates/startup" "/run/snikket-proxy/sites-enabled/startup";
fi

exec s6-svscan "$runtime/services"
