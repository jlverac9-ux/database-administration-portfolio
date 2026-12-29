#!/bin/bash

# PostgreSQL Health Check
# PostgreSQL 17 - Laboratory Project

set -u

DB_HOST="${PGHOST:-localhost}"
DB_PORT="${PGPORT:-5432}"
DB_USER="${PGUSER:-postgres}"
DB_NAME="${PGDATABASE:-postgres}"

echo "===================================="
echo " PostgreSQL Health Check"
echo "===================================="

if ! pg_isready -h "$DB_HOST" -p "$DB_PORT" -U "$DB_USER" -d "$DB_NAME" -q; then
    echo "STATUS: PostgreSQL is unavailable"
    exit 1
fi

echo "STATUS: PostgreSQL is available"

ROLE=$(psql -X -h "$DB_HOST" -p "$DB_PORT" -U "$DB_USER" -d "$DB_NAME" -Atc 
    "SELECT CASE WHEN pg_is_in_recovery() THEN 'STANDBY' ELSE 'PRIMARY' END;" 2>/dev/null) || {
    echo "ERROR: Unable to determine database role"
    exit 2
}

echo "DATABASE ROLE: $ROLE"

if [ "$ROLE" = "PRIMARY" ]; then
    echo ""
    echo "Replication status:"

    psql -X -h "$DB_HOST" -p "$DB_PORT" -U "$DB_USER" -d "$DB_NAME" -c \
        "SELECT application_name, client_addr, state, sync_state, sent_lsn, write_lsn, flush_lsn, replay_lsn FROM pg_stat_replication;"

elif [ "$ROLE" = "STANDBY" ]; then
    echo ""
    echo "Standby replication status:"

    psql -X -h "$DB_HOST" -p "$DB_PORT" -U "$DB_USER" -d "$DB_NAME" -c \
        "SELECT status, sender_host, sender_port, slot_name, latest_end_lsn, latest_end_time FROM pg_stat_wal_receiver;"
fi

echo ""
echo "Health check completed."
