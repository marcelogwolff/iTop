#!/bin/sh
# Runs the iTop background tasks in a loop (cron.php exits by itself after `cron_max_execution_time`)
set -eu

: "${ITOP_CRON_USER:?ITOP_CRON_USER is required}"
: "${ITOP_CRON_PASSWORD:?ITOP_CRON_PASSWORD is required}"

# Credentials go through a private file, so that they do not appear in the process list
umask 077
PARAM_FILE=$(mktemp)
printf 'auth_user=%s\nauth_pwd=%s\n' "$ITOP_CRON_USER" "$ITOP_CRON_PASSWORD" > "$PARAM_FILE"
unset ITOP_CRON_PASSWORD

PID=''
trap 'if [ -n "$PID" ]; then kill "$PID" 2>/dev/null || true; fi; rm -f "$PARAM_FILE"; exit 0' TERM INT

# Back to the default, for the files created by the tasks
umask 022
cd /var/www/html
while true; do
	if [ -f conf/production/config-itop.php ]; then
		php webservices/cron.php --param_file="$PARAM_FILE" &
	else
		echo 'iTop is not installed yet, waiting for the setup to be completed...'
		sleep 1 &
	fi
	PID=$!
	wait "$PID" || echo "cron.php failed, will retry"
	sleep 30 &
	PID=$!
	wait "$PID" || true
done
