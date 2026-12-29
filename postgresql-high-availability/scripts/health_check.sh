
#!/bin/bash

# PostgreSQL 17 + pg_auto_failover 2.2
# Cluster Health Check
#
# Run as the postgres operating system user.
# Requires PGDATA and pg_autoctl configuration.

set -u

DB_HOST="${PGHOST:-localhost}"
DB_PORT="${PGPORT:-5432}"
DB_USER="${PGUSER:-postgres}"
DB_NAME="${PGDATABASE:-postgres}"
PG_AUTOCTL="${PG_AUTOCTL:-pg_autoctl}"

LOG_DIR="${HEALTHCHECK_LOG_DIR:-${HOME:-/var/lib/pgsql}/logs/pg_auto_failover}"
DATE=$(date '+%Y-%m-%d')
LOG_FILE="${LOG_DIR}/health_check_${DATE}.log"

ERRORS=0

PSQL=(
    psql -X -v ON_ERROR_STOP=1
    -h "$DB_HOST"
    -p "$DB_PORT"
    -U "$DB_USER"
    -d "$DB_NAME"
)

# Create log directory
if ! mkdir -p "$LOG_DIR" || [ ! -w "$LOG_DIR" ]; then
    echo "CRITICAL: Cannot create or write to log directory: $LOG_DIR" >&2
    exit 10
fi

# Send output to console and timestamped log
exec > >(
    while IFS= read -r line || [[ -n "$line" ]]; do
        printf '[%s] %s\n' "$(date '+%Y-%m-%d %H:%M:%S')" "$line" |
            tee -a "$LOG_FILE"
    done
) 2>&1

echo "=========================================="
echo " PostgreSQL / pg_auto_failover Health Check"
echo "=========================================="
echo "Execution started: $(date '+%Y-%m-%d %H:%M:%S')"
echo "Host: $(hostname)"
echo "Log file: $LOG_FILE"

# 1. PostgreSQL availability
echo
echo "[1] PostgreSQL availability"

if ! pg_isready -h "$DB_HOST" -p "$DB_PORT" -d "$DB_NAME" -q; then
    echo "CRITICAL: PostgreSQL is unavailable"
    exit 1
fi

echo "OK: PostgreSQL is accepting connections"

# 2. Database role
echo
echo "[2] Database role"

if ! ROLE=$("${PSQL[@]}" -Atc \
    "SELECT CASE WHEN pg_is_in_recovery()
     THEN 'STANDBY' ELSE 'PRIMARY' END;"); then
    echo "CRITICAL: Unable to determine database role"
    exit 2
fi

echo "Role: $ROLE"

# 3. Local pg_auto_failover state
echo
echo "[3] Local pg_auto_failover state"

if ! command -v "$PG_AUTOCTL" >/dev/null 2>&1; then
    echo "CRITICAL: pg_autoctl executable not found"
    exit 3
fi

if ! "$PG_AUTOCTL" show state --local; then
    echo "CRITICAL: Unable to retrieve local pg_auto_failover state"
    ERRORS=$((ERRORS + 1))
fi

# 4. Monitor cluster state
echo
echo "[4] Monitor cluster state"

if ! "$PG_AUTOCTL" show state; then
    echo "CRITICAL: Unable to retrieve cluster state from monitor"
    ERRORS=$((ERRORS + 1))
fi

# 5. Replication status
echo
echo "[5] PostgreSQL replication status"

if [ "$ROLE" = "PRIMARY" ]; then

    if ! "${PSQL[@]}" -c "
        SELECT application_name,
               client_addr,
               state,
               sync_state,
               sent_lsn,
               write_lsn,
               flush_lsn,
               replay_lsn
        FROM pg_stat_replication;
    "; then
        echo "CRITICAL: Unable to retrieve replication information"
        ERRORS=$((ERRORS + 1))
    fi

elif [ "$ROLE" = "STANDBY" ]; then

    if ! "${PSQL[@]}" -c "
        SELECT status,
               sender_host,
               sender_port,
               slot_name,
               latest_end_lsn,
               latest_end_time
        FROM pg_stat_wal_receiver;
    "; then
        echo "CRITICAL: Unable to retrieve WAL receiver information"
        ERRORS=$((ERRORS + 1))
    fi

else
    echo "CRITICAL: Unexpected PostgreSQL role: $ROLE"
    ERRORS=$((ERRORS + 1))
fi

# 6. Final result
echo
echo "=========================================="
echo "Execution finished: $(date '+%Y-%m-%d %H:%M:%S')"

if [ "$ERRORS" -eq 0 ]; then
    echo "RESULT: No command execution errors detected"
    exit 0
else
    echo "RESULT: Health check completed with errors: $ERRORS"
    exit 4
fi

