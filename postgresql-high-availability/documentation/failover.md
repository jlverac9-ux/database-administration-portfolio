# PostgreSQL High Availability - Failover Procedure

## 1. Objective

This document describes the failover process in a PostgreSQL 17 environment managed by pg_auto_failover 2.2.

The objective is to restore database availability when the primary node becomes unavailable.

## 2. Failover Overview

A failover is the process of promoting a standby node to become the new primary database server.

pg_auto_failover uses its monitor to coordinate node states and manage the failover process.

## 3. Failover Scenarios

Examples of failure scenarios include:

- Primary PostgreSQL service failure.
- Primary database server operating system failure.
- Network connectivity loss.
- Primary node becoming unhealthy.
- Database replication problems.

Not every failure scenario automatically results in a safe promotion. The monitor evaluates the reported node states and configured conditions.

## 4. Failover Process

The general failover sequence is:

1. The primary node becomes unavailable or reports an unhealthy state.
2. The monitor detects the failure through node monitoring.
3. The monitor evaluates the cluster state.
4. The standby node transitions through the required states.
5. The standby is promoted to primary.
6. Applications reconnect to the new primary.

## 5. Post-Failover Validation

After failover, verify the following:

### Database role

sql
SELECT pg_is_in_recovery();


Expected result on the new primary:

text
f


### Database availability

bash
pg_isready -h localhost -p 5432


### Replication status

sql
SELECT application_name, state, sync_state
FROM pg_stat_replication;


The new primary should report the connected standby when replication has been re-established.

## 6. Former Primary Recovery

The former primary must not be started as an independent writable primary.

It must be safely reconciled with the current cluster state and rejoined as a standby using the appropriate pg_auto_failover recovery procedure.

## 7. Important Considerations

- Verify that the former primary cannot continue accepting writes.
- Avoid split-brain scenarios.
- Confirm the new primary is accepting connections.
- Verify replication after the cluster stabilizes.
- Review PostgreSQL and pg_auto_failover logs.
- Validate application connectivity.

## 8. Conclusion

Failover is a critical component of PostgreSQL High Availability.

A controlled and validated failover procedure helps reduce service interruption and maintain database consistency.
