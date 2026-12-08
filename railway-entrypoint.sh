#!/usr/bin/env bash
# Maps Railway onto Reactive Resume: checks the setup, creates the owner's account on a
# loopback-only port on the first boot, then starts the server on $PORT with sign-up closed
# (FLAG_DISABLE_SIGNUPS, default true). Any problem shows a page instead of a crash loop.
set -u
cd /app
PORT="${PORT:-3000}"
DATA="${LOCAL_STORAGE_PATH:-/app/data}"

notice() {
	echo "NOTICE: $1" >&2
	export NOTICE_REASON="$1"
	exec setpriv --reuid=node --regid=node --init-groups node /railway/notice.cjs
}
run_as_node() { setpriv --reuid=node --regid=node --init-groups "$@"; }

# 1. Memory. One Node.js process: about 0.2 GB at rest; PDF export and picture processing add
# to it. Below the floor it shows a page instead of being OOM-killed in a loop.
# MEMORY_CHECK=false skips the check.
FLOOR_MB="${MEMORY_FLOOR_MB:-400}"
if [ "${MEMORY_CHECK:-true}" != false ] && [ -r /sys/fs/cgroup/memory.max ]; then
	max=$(cat /sys/fs/cgroup/memory.max)
	if [ "$max" != max ] && [ "$max" -lt $((FLOOR_MB * 1024 * 1024)) ]; then
		notice "This service has $((max / 1024 / 1024)) MB of memory; Reactive Resume needs at least ${FLOOR_MB} MB. Raise the memory limit in the service's Settings, or set MEMORY_CHECK=false to try anyway."
	fi
fi

# 2. Uploaded pictures live in $DATA: it must be a volume, or every redeploy deletes them.
if [ -z "${S3_BUCKET:-}" ] && ! mountpoint -q "$DATA"; then
	notice "No volume is mounted at $DATA, so uploaded pictures would be lost at the next redeploy. Attach a volume to the Reactive Resume service at $DATA."
fi

# 3. Variables the server would otherwise refuse with a stack trace.
case "${APP_URL:-}" in
	http://?*.?*|https://?*.?*) ;;
	*) notice "APP_URL ('${APP_URL:-}') is not a full address. Generate a domain in the service's Settings > Networking (APP_URL follows it), or set APP_URL to https://your.domain." ;;
esac
auth_secret="${AUTH_SECRET:-}"
[ ${#auth_secret} -ge 32 ] || notice "AUTH_SECRET is missing or shorter than 32 characters. Set it to a long random string (openssl rand -hex 32); changing it later signs everyone out."
if [ -n "${ENCRYPTION_SECRET:-}" ] && [ ${#ENCRYPTION_SECRET} -lt 32 ]; then
	notice "ENCRYPTION_SECRET is shorter than 32 characters. Set it to a long random string, or clear it to turn off saved AI keys."
fi
case "${DATABASE_URL:-}" in
	postgres://*|postgresql://*) ;;
	*) notice "DATABASE_URL is empty or not a postgres:// address. Set it to \${{Postgres.DATABASE_URL}}." ;;
esac
case "${FLAG_DISABLE_SIGNUPS:-true}" in
	true|false) ;;
	*) notice "FLAG_DISABLE_SIGNUPS must be true or false (it is '${FLAG_DISABLE_SIGNUPS}')." ;;
esac
export FLAG_DISABLE_SIGNUPS="${FLAG_DISABLE_SIGNUPS:-true}"

# 4. Railway mounts volumes owned by root; the app runs as node (uid 1000). -h changes a
# symlink itself, never what it points to.
if [ "$(id -u)" = 0 ] && [ -d "$DATA" ]; then find "$DATA" ! -user node -exec chown -h node:node {} +; fi

echo "railway: waiting for the database"
for i in $(seq 1 150); do
	err=$(node /railway/db.cjs 'select 1' 2>&1 >/dev/null) && break
	case "$err" in
		*"password authentication failed"*|*"does not exist"*)
			notice "The database refused the connection: $err. Check DATABASE_URL against the Postgres service's variables." ;;
	esac
	[ "$i" = 150 ] && notice "The database did not answer for 12 minutes (${err:-no error}). Check that the Postgres service is running and that DATABASE_URL points at it."
	sleep 5
done

# 5. First boot: no account yet. Create the owner's from the variables, before anyone else can
# reach the instance. Editing these variables later has no effect.
users=$(node /railway/db.cjs 'select count(*) from "user"' 2>/dev/null || echo 0)
if [ "${users:-0}" = 0 ]; then
	case "${REACTIVE_RESUME_ADMIN_EMAIL:-}" in
		?*@?*.?*) ;;
		*) notice "REACTIVE_RESUME_ADMIN_EMAIL ('${REACTIVE_RESUME_ADMIN_EMAIL:-}') is not an email address. Set it to the email you will sign in with." ;;
	esac
	pw="${REACTIVE_RESUME_ADMIN_PASSWORD:-}"; len=${#pw}
	if [ "$len" -lt 12 ] || [ "$len" -gt 64 ]; then
		notice "REACTIVE_RESUME_ADMIN_PASSWORD must be 12 to 64 characters (it is $len). It is only used to create your account on the first boot."
	fi
	echo "railway: no account yet; starting Reactive Resume on a loopback-only port to create the owner's (the first boot also creates the tables)"
	export SEED_PORT=3999
	PORT=$SEED_PORT FLAG_DISABLE_SIGNUPS=false NODE_OPTIONS="--import=/railway/loopback.mjs ${NODE_OPTIONS:-}" \
		setsid setpriv --reuid=node --regid=node --init-groups node apps/server/dist/index.mjs > >(tee /tmp/seed.log) 2>&1 &
	seed=$!
	out=$(node /railway/seed.cjs 2>&1); rc=$?
	kill -TERM -- -"$seed" 2>/dev/null; wait "$seed" 2>/dev/null
	users=$(node /railway/db.cjs 'select count(*) from "user"' 2>/dev/null || echo 0)
	if [ "${users:-0}" = 0 ]; then
		if [ "$rc" = 3 ]; then
			notice "Reactive Resume did not start while creating your account: $(grep -v '^\s*$' /tmp/seed.log | tail -n 4 | sed -E 's#postgres(ql)?://[^ ]+#[DATABASE_URL]#g' | cut -c1-300 | tr '\n' ' ')"
		fi
		notice "Creating your account failed: ${out:-no answer}"
	fi
	echo "railway: account ${REACTIVE_RESUME_ADMIN_EMAIL} created"
fi

# 6. The real server on $PORT. Run as a child, so a failure at startup (a malformed variable
# the server rejects) turns into the notice page instead of a restart loop.
echo "railway: starting Reactive Resume (sign-up closed: $FLAG_DISABLE_SIGNUPS)"
run_as_node node apps/server/dist/index.mjs > >(tee /tmp/server.log) 2>&1 &
pid=$!
trap 'kill -TERM "$pid" 2>/dev/null; wait "$pid"; exit 0' TERM INT
started=$(date +%s)
wait "$pid"; code=$?
if [ "$code" != 0 ] && [ $(($(date +%s) - started)) -lt 300 ]; then
	notice "Reactive Resume stopped at startup (exit $code): $(grep -v '^\s*$' /tmp/server.log | tail -n 4 | sed -E 's#postgres(ql)?://[^ ]+#[DATABASE_URL]#g' | cut -c1-300 | tr '\n' ' ')"
fi
exit "$code"
