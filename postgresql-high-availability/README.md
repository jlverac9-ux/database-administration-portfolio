# PostgreSQL High Availability with pg_auto_failover

## 1. Project Overview

This project documents the design and implementation of a PostgreSQL High Availability (HA) environment using pg_auto_failover.

The main objective is to provide database service continuity through synchronous replication, failure detection, and failover management.

## 2. Lab Environment

| Component | Technology |
|---|---|
| Database | PostgreSQL 17 |
| HA Management | pg_auto_failover 2.2 |
| Operating System | Red Hat Enterprise Linux 10 |
| Replication | Streaming Replication |
| Replication Mode | Synchronous |
| Architecture | Two database nodes and one monitor |

## 3. Architecture

The laboratory environment consists of three independent nodes:

- **pg-node-01:** Primary PostgreSQL database server.
- **pg-node-02:** Secondary PostgreSQL database server.
- **pg-monitor-01:** pg_auto_failover monitor responsible for coordinating node states and failover decisions.

## 4. High Availability Features

- PostgreSQL streaming replication.
- Synchronous replication configuration.
- Primary and secondary node management.
- Failure detection and health monitoring.
- Automated failover.
- Controlled switchover.
- Node recovery and rejoining.
- Backup and recovery procedures.

## 5. Recovery Objectives

- **RPO (Recovery Point Objective):** Potential data loss during a failure.
- **RTO (Recovery Time Objective):** Time required to restore database service.

Synchronous replication can help achieve zero data loss for acknowledged transactions under specific failure conditions. Actual RPO and RTO depend on the cluster configuration and failure scenario.

## 6. Project Structure

- `architecture/` - Architecture diagrams and design documentation.
- `configuration/` - Example PostgreSQL and pg_auto_failover configurations.
- `scripts/` - Monitoring and administration scripts.
- `documentation/` - Failover, switchover, backup, and recovery procedures.

## 7. Disclaimer

This is a laboratory and educational project. All hostnames, configurations, and examples are illustrative and do not represent production infrastructure.
