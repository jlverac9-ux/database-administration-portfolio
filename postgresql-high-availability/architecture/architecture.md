# PostgreSQL High Availability Architecture

## 1. Overview

This document describes the architecture of a PostgreSQL 17 High Availability (HA) laboratory environment using pg_auto_failover 2.2 on Red Hat Enterprise Linux 10.

The solution consists of two PostgreSQL database nodes and one dedicated monitor node.

The architecture is designed to provide database availability, synchronous replication, failure detection, and automated failover coordination.

## 2. Architecture Components

### 2.1 Primary Database Node

**Hostname:** pg-node-01

Responsibilities:

- Run the primary PostgreSQL 17 instance.
- Accept read and write database connections.
- Generate and send WAL records to the secondary node.
- Participate in the pg_auto_failover state management process.

### 2.2 Secondary Database Node

**Hostname:** pg-node-02

Responsibilities:

- Maintain a standby PostgreSQL instance.
- Receive WAL records from the primary node through streaming replication.
- Keep its data synchronized with the primary.
- Become the new primary when a valid failover is coordinated.

### 2.3 Monitor Node

**Hostname:** pg-monitor-01

Responsibilities:

- Maintain information about the database nodes.
- Monitor node health and reported states.
- Coordinate node state transitions.
- Manage failover and switchover decisions.

The monitor does not store or replicate the PostgreSQL application data. WAL replication occurs directly between the database nodes.

## 3. Logical Architecture

```text
                 +----------------------+
                 |    Monitor Node      |
                 |   pg-monitor-01      |
                 |                      |
                 |   pg_auto_failover   |
                 +----------+-----------+
                            |
                   Node monitoring
                   and coordination
                            |
              +-------------+-------------+
              |                           |
              v                           v
+-------------------------+   +-------------------------+
|     Primary Node        |   |     Secondary Node      |
|     pg-node-01          |   |     pg-node-02          |
|                         |   |                         |
|   PostgreSQL 17         |   |   PostgreSQL 17         |
|   Read / Write          |   |   Standby / Read-only   |
|                         |   |                         |
+------------+------------+   +------------^------------+
             |                             |
             +-----------------------------+
                 Streaming Replication
                    (WAL records)
                 Synchronous mode
```

## 4. Replication Architecture

PostgreSQL streaming replication transfers Write-Ahead Log (WAL) records from the primary database node to the standby node.

In synchronous replication mode, transaction commit behavior depends on the configured synchronous replication policy and the availability of the required standby acknowledgements.

This configuration helps reduce the risk of data loss during a primary node failure.

## 5. Failover Process

When the primary node becomes unavailable, pg_auto_failover evaluates the node states and coordinates the appropriate state transitions.

The general process is:

1. The monitor detects that the primary node is unhealthy or no longer reporting its expected state.
2. The monitor evaluates the cluster state and failover conditions.
3. The standby node can be promoted to primary when the required conditions are met.
4. The database service is restored through the promoted node.
5. The former primary must be recovered and rejoined as a standby when it becomes available.

Actual failover behavior depends on the cluster configuration, replication state, and failure scenario.

## 6. Recovery Objectives

### Recovery Point Objective (RPO)

The amount of data that may be lost following a failure.

Synchronous replication can provide zero data loss for acknowledged transactions under appropriate configuration and failure conditions.

### Recovery Time Objective (RTO)

The time required to restore database service after a failure.

RTO depends on failure detection, monitor coordination, standby promotion, and application reconnection.

## 7. Important Design Considerations

- The monitor should run independently from the database nodes.
- Database nodes must have reliable network connectivity.
- Synchronous replication requirements must be validated before production use.
- Failover and recovery procedures must be tested.
- Fencing or another mechanism to prevent simultaneous primary operation must be considered in production designs.
- Backup and recovery procedures remain necessary even when replication is enabled.

## 8. Scope

This architecture is intended for laboratory and educational purposes.

All hostnames and components are illustrative. Production deployment requires additional validation of network design, security, storage, monitoring, and disaster recovery procedures.
