# VSAM File Management Toolkit (Z/OS)

## Overview
A comprehensive **VSAM management toolkit** for a CICS-based online banking system. Manages KSDS customer lookup files, alternate index paths, RRDS transaction logs, and automated reorganization/backup utilities. Designed for production environments with high-volume CICS read/write activity.

## Architecture

```
┌──────────────────────────────────────────────────────┐
│                    CICS REGION                        │
│                                                       │
│  ┌──────────┐   ┌──────────┐   ┌──────────────────┐ │
│  │ CICS     │   │ CICS     │   │ CICS             │ │
│  │ INQUIRY  │──▶│ UPDATE   │──▶│ BROWSE           │ │
│  │ (VSREAD) │   │ (VSUPDT) │   │ (VSBRWS)         │ │
│  └────┬─────┘   └────┬─────┘   └────────┬─────────┘ │
│       │              │                    │           │
└───────┼──────────────┼────────────────────┼───────────┘
        │              │                    │
        ▼              ▼                    ▼
 ┌─────────────────────────────────────────────────┐
 │           VSAM CLUSTER: CUST.MASTER.KSDS        │
 │           (SHAREOPTIONS 2 3)                     │
 │                                                   │
 │  Primary Key: CUSTOMER-ID (10 bytes)             │
 │  AIX Path 1: CUSTOMER-NAME (CUST.NAME.AIX)      │
 │  AIX Path 2: ACCOUNT-NUM  (CUST.ACCT.AIX)       │
 │                                                   │
 │  CI SIZE: 4096  │  CA SIZE: SMS-MANAGED          │
 │  FREESPACE: CI(20) CA(15)                        │
 └─────────────────────────────────────────────────┘
        │
        ▼ (NIGHTLY BATCH)
 ┌──────────────────────────────────────┐
 │  REORG JOB: BACKUP ▶ REPRO ▶ RELOAD │
 │  MONITORS CI/CA SPLITS               │
 │  AUTO-REORG IF SPLITS > THRESHOLD    │
 └──────────────────────────────────────┘
```

## Components

### IDCAMS Control Cards
| Member        | Description                                         |
|--------------|------------------------------------------------------|
| `DEFKSDS`    | DEFINE CLUSTER — KSDS with FREESPACE, SHAREOPTIONS  |
| `DEFAIX`     | DEFINE AIX and PATH for name/account lookups         |
| `DEFRDS`     | DEFINE CLUSTER — RRDS for transaction logging        |
| `BLDAIX`     | BLDINDEX for alternate index population              |
| `REORGAN`    | Full REPRO-based reorganization utility               |
| `BACKUP`     | EXPORT/IMPORT backup and recovery                     |
| `LISTALL`    | LISTCAT with split analysis and health check          |

### COBOL Programs
| Program       | Description                                         |
|--------------|------------------------------------------------------|
| `VSREAD`     | KSDS random READ by primary key and AIX path         |
| `VSUPDT`     | KSDS sequential update with REWRITE and DELETE        |
| `VSBRWS`     | KSDS forward/backward BROWSE with START/READNEXT     |
| `VSLOAD`     | Batch KSDS initial load from sequential file          |
| `VSSTATS`    | Reads LISTCAT output, calculates split ratios         |

### Copybooks
| Member        | Description                                         |
|--------------|------------------------------------------------------|
| `CPYVSCST`   | VSAM customer master record layout                   |
| `CPYVSLOG`   | RRDS transaction log record layout                    |
| `CPYVSERR`   | VSAM file status error handler fields                 |

## Key Senior-Level Patterns

- **SHAREOPTIONS**: 2 3 for CICS read integrity with batch update window
- **CI/CA FREESPACE**: Tuned 20%/15% to minimize splits under write-heavy load
- **Alternate Indexes**: Non-unique AIX with UPGRADE for real-time sync
- **RRDS Performance**: Fixed-slot relative record for sub-millisecond logging
- **Split Monitoring**: Automated detection triggers reorganization
- **EXPORT/IMPORT**: Portable backup strategy vs REPRO
- **Status Code Handling**: Complete VSAM status code decode (35, 22, 23, etc.)
- **CICS File Control**: Proper RESP/RESP2 handling with retry logic
