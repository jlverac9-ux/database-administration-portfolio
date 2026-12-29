
#!/bin/bash

# PostgreSQL 17 + pg_auto_failover 2.2
# Cluster Health Check

set -u
umask 077

DB_HOST="${PGHOST:-localhost}"
DB_PORT="${PGPORT:-5432}"
DB_USER="${PGUSER:-postgres}"
DB_NAME="${PGDATABASE:-postgres}"
PG_AUTOCTL="${PG_AUTOCTL:-pg_autoctl}"

LOG_DIR="${LOG_DIR:-$HOME/logs/pg_auto_failover}"
DATE=$(date '+%Y-%m-%d')
TIMESTAMP=$(date '+%Y-%m-%d %H:%M:%S')
LOG_FILE="${LOG_DIR}/health_check_${DATE}.log"

ERRORS=0

# Create log directory
if ! mkdir -p "$LOG_DIR"; then
    echo "CRITICAL: Cannot create log directory: $LOG_DIR"
    exit 5
fi

# Send output to console and log file
exec > >(tee -a "$LOG_FILE") 2>&1

PSQL=(psql -X -v ON_ERROR_STOP=1
      -h "$DB_HOST" -p "$DB_PORT"
      -U "$DB_USER" -d "$DB_NAME")

echo
echo "================================================"
echo " PostgreSQL / pg_auto_failover Health Check"
echo "================================================"
echo "Execution time: $TIMESTAMP"
echo "Host: $(hostname)"
echo "Log file: $LOG_FILE"

# 1. PostgreSQL availability
echo
echo "[1] PostgreSQL availability"

if ! pg_isready -h "$DB_HOST" -p "$DB_PORT" -q; then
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

echo "Database role: $ROLE"

# 3. Local pg_auto_failover state
echo
echo "[3] Local pg_auto_failover state"

if ! command -v "$PG_AUTOCTL" >/dev/null 2>&1; then
    echo "CRITICAL: pg_autoctl executable not found"
    ERRORS=$((ERRORS + 1))
else
    if ! "$PG_AUTOCTL" show state --local; then
        echo "ERROR: Unable to retrieve local state"
        ERRORS=$((ERRORS + 1))
    fi

    # 4. Monitor cluster state
    echo
    echo "[4] Monitor cluster state"

    if ! "$PG_AUTOCTL" show state; then
        echo "ERROR: Unable to retrieve Monitor state"
        ERRORS=$((ERRORS + 1))
    fi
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
        echo "ERROR: Unable to retrieve replication information"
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
        echo "ERROR: Unable to retrieve WAL receiver information"
        ERRORS=$((ERRORS + 1))
    fi
fi

# 6. Final result
echo
echo "================================================"

if [ "$ERRORS" -eq 0 ]; then
    echo "RESULT: No command execution errors detected"
    echo "Health check completed successfully"
    EXIT_CODE=0
else
    echo "RESULT: Health check completed with errors"
    echo "Number of errors: $ERRORS"
    EXIT_CODE=4
fi

echo "Finished: $(date '+%Y-%m-%d %H:%M:%S')"
echo "================================================"

exit "$EXIT_CODE"


