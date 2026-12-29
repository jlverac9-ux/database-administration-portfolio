# PostgreSQL High Availability - Recovery Procedure

## 1. Objective

This document describes the recovery procedure for a PostgreSQL node after a failover event in a pg_auto_failover managed environment.

The objective is to safely restore the failed node and rejoin it to the cluster as a standby.

## 2. Recovery Overview

After a failover, the former primary must be reconciled with the new cluster state before it can resume participation.

The recovery process must ensure that only one primary node is accepting writes.

## 3. Recovery Prerequisites

Before starting recovery:

- Confirm that the new primary is operational.
- Verify that applications are connected to the correct primary.
- Confirm that the former primary cannot accept independent writes.
- Check network connectivity between database nodes and the monitor.
- Review PostgreSQL and pg_auto_failover logs.

## 4. Recovery Process

The general recovery sequence is:

1. Identify the current primary node.
2. Verify the current cluster state using pg_auto_failover.
3. Inspect the former primary and determine its recovery requirements.
4. Allow pg_auto_failover to coordinate the node state transitions.
5. Reinitialize the former primary as a standby when required.
6. Wait for streaming replication to become operational.
7. Verify replication and cluster health.

The exact recovery procedure depends on the node state and the divergence between the former primary and the current primary.

## 5. Validation

### Check database role

```sql
SELECT pg_is_in_recovery();
```

Expected result on the recovered standby:

```text
t
```

### Check WAL receiver

```sql
SELECT status, sender_host, sender_port
FROM pg_stat_wal_receiver;
```

### Check replication from the primary

```sql
SELECT application_name, state, sync_state
FROM pg_stat_replication;
```

### Check pg_auto_failover state

```bash
pg_autoctl show state
```

Confirm that the recovered node is reported as a secondary and that the cluster has reached a stable state.

## 6. Recovery Considerations

- Never manually promote the former primary without evaluating the cluster state.
- Do not allow two independent writable primary nodes.
- Reinitialization may be required if the former primary has diverged.
- Confirm synchronous replication is restored.
- Validate database consistency and application connectivity.
- Review logs after recovery.

## 7. Conclusion

A safe recovery procedure is essential for maintaining PostgreSQL High Availability.

The recovered node must rejoin the cluster under the coordination of pg_auto_failover and operate as a standby of the current primary.
