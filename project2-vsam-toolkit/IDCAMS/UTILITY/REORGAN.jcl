//*================================================================*
//*  MEMBER  : REORGAN                                              *
//*  DESC    : FULL VSAM KSDS REORGANIZATION PROCEDURE              *
//*            ELIMINATES CI/CA SPLITS AND RECLAIMS FREESPACE       *
//*                                                                  *
//*  PROCEDURE:                                                      *
//*    STEP1: VERIFY BASE CLUSTER INTEGRITY                         *
//*    STEP2: EXPORT (PORTABLE BACKUP)                              *
//*    STEP3: REPRO TO SEQUENTIAL BACKUP                            *
//*    STEP4: DELETE AND REDEFINE CLUSTER                           *
//*    STEP5: REPRO FROM SEQUENTIAL BACK TO VSAM                   *
//*    STEP6: REBUILD ALTERNATE INDEXES                             *
//*    STEP7: VERIFY AND LISTCAT                                    *
//*                                                                  *
//*  CICS IMPACT:                                                    *
//*    CLOSE CICS FILE BEFORE STEP3, REOPEN AFTER STEP7            *
//*    COORDINATE WITH CICS SYSTEMS TEAM                            *
//*                                                                  *
//*  SCHEDULE: WEEKLY (SUNDAY BATCH WINDOW) OR ON-DEMAND            *
//*            TRIGGER: CI SPLIT RATIO > 10%                        *
//*================================================================*
//VSREORG  JOB (ACCT001,'VSAM-TK'),
//            'VSAM REORG',
//            CLASS=A,MSGCLASS=X,
//            NOTIFY=&SYSUID,
//            TIME=(1,0)
//*
//  SET HLQ=PROD.CUST.MASTER
//  SET BKPHLQ=PROD.CUST.BACKUP
//*
//*------- STEP1: VERIFY INTEGRITY BEFORE REORG -------*
//STEP010  EXEC PGM=IDCAMS
//SYSPRINT DD SYSOUT=*
//SYSIN    DD *
  VERIFY DATASET(&HLQ..KSDS)
/*
//*
//*------- STEP2: EXPORT PORTABLE BACKUP -------*
//STEP020  EXEC PGM=IDCAMS,
//         COND=(0,NE,STEP010)
//SYSPRINT DD SYSOUT=*
//SYSIN    DD *
  EXPORT &HLQ..KSDS                       -
         OUTFILE(EXPFILE)                  -
         TEMPORARY
/*
//EXPFILE  DD DSN=&BKPHLQ..EXPORT,
//            DISP=(NEW,CATLG,DELETE),
//            UNIT=SYSDA,
//            SPACE=(CYL,(600,100),RLSE)
//*
//*------- STEP3: REPRO TO SEQUENTIAL (SECOND BACKUP) -------*
//STEP030  EXEC PGM=IDCAMS,
//         COND=(0,NE,STEP020)
//SYSPRINT DD SYSOUT=*
//SYSIN    DD *
  REPRO INDATASET(&HLQ..KSDS)             -
        OUTDATASET(&BKPHLQ..SEQBKP)       -
        COUNT(999999999)
/*
//         DD DSN=&BKPHLQ..SEQBKP,
//            DISP=(NEW,CATLG,DELETE),
//            UNIT=SYSDA,
//            SPACE=(CYL,(500,100),RLSE),
//            DCB=(RECFM=FB,LRECL=500,BLKSIZE=0)
//*
//*------- STEP4: DELETE AND REDEFINE WITH FRESH FREESPACE -------*
//STEP040  EXEC PGM=IDCAMS,
//         COND=(0,NE,STEP030)
//SYSPRINT DD SYSOUT=*
//SYSIN    DD *
  DELETE &HLQ..KSDS                        -
         CLUSTER                           -
         PURGE

  DEFINE CLUSTER                            -
    (NAME(&HLQ..KSDS)                      -
     INDEXED                                -
     RECORDSIZE(400 500)                    -
     KEYS(10 0)                             -
     SHAREOPTIONS(2 3)                      -
     SPEED                                  -
     ERASE                                  -
     REUSE)                                 -
    DATA                                    -
    (NAME(&HLQ..KSDS.DATA)                 -
     CONTROLINTERVALSIZE(4096)              -
     FREESPACE(20 15)                       -
     CYLINDERS(500 100))                    -
    INDEX                                   -
    (NAME(&HLQ..KSDS.INDEX)               -
     CONTROLINTERVALSIZE(2048)              -
     CYLINDERS(50 10))
/*
//*
//*------- STEP5: RELOAD FROM SEQUENTIAL BACKUP -------*
//STEP050  EXEC PGM=IDCAMS,
//         COND=(0,NE,STEP040)
//SYSPRINT DD SYSOUT=*
//SYSIN    DD *
  REPRO INDATASET(&BKPHLQ..SEQBKP)        -
        OUTDATASET(&HLQ..KSDS)
/*
//*
//*------- STEP6: REBUILD ALTERNATE INDEXES -------*
//STEP060  EXEC PGM=IDCAMS,
//         COND=(0,NE,STEP050)
//SYSPRINT DD SYSOUT=*
//IDCUT1   DD UNIT=SYSDA,SPACE=(CYL,(50,10))
//IDCUT2   DD UNIT=SYSDA,SPACE=(CYL,(50,10))
//SYSIN    DD *
  BLDINDEX                                  -
    INDATASET(&HLQ..KSDS)                  -
    OUTDATASET(PROD.CUST.NAME.AIX)         -
    EXTERNALSORT

  BLDINDEX                                  -
    INDATASET(&HLQ..KSDS)                  -
    OUTDATASET(PROD.CUST.ACCT.AIX)         -
    EXTERNALSORT
/*
//*
//*------- STEP7: VERIFY AND REPORT -------*
//STEP070  EXEC PGM=IDCAMS,
//         COND=(0,NE,STEP060)
//SYSPRINT DD SYSOUT=*
//SYSIN    DD *
  VERIFY DATASET(&HLQ..KSDS)
  VERIFY DATASET(PROD.CUST.NAME.AIX)
  VERIFY DATASET(PROD.CUST.ACCT.AIX)

  LISTCAT ENTRIES(&HLQ..KSDS)              -
          ALL

  LISTCAT ENTRIES(PROD.CUST.NAME.AIX)      -
          ALL
/*
//*
//*------- CLEANUP SEQUENTIAL BACKUP (KEEP EXPORT) -------*
//CLEANUP  EXEC PGM=IDCAMS,
//         COND=(0,NE,STEP070)
//SYSPRINT DD SYSOUT=*
//SYSIN    DD *
  DELETE &BKPHLQ..SEQBKP PURGE
  SET MAXCC = 0
/*
//
