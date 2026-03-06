//*================================================================*
//*  MEMBER  : BACKUP                                               *
//*  DESC    : EXPORT/IMPORT BACKUP AND RECOVERY FOR VSAM KSDS     *
//*            SUPPORTS FULL BACKUP AND POINT-IN-TIME RECOVERY      *
//*                                                                  *
//*  EXPORT ADVANTAGES OVER REPRO:                                   *
//*    - PRESERVES CLUSTER DEFINITION (PORTABLE)                    *
//*    - SINGLE FILE CONTAINS DATA + METADATA                       *
//*    - FASTER RECOVERY VIA IMPORT (NO REDEFINE NEEDED)            *
//*    - SUPPORTS TEMPORARY/PERMANENT DISCONNECT                     *
//*                                                                  *
//*  RECOVERY SCENARIOS:                                             *
//*    A) FULL RECOVERY  - IMPORT REPLACE FROM LATEST EXPORT        *
//*    B) PARTIAL REPRO  - REPRO FROMKEY/TOKEY FOR RANGE RECOVERY   *
//*    C) POINT-IN-TIME  - IMPORT SPECIFIC DATED EXPORT FILE        *
//*================================================================*
//VSBKUP   JOB (ACCT001,'VSAM-TK'),
//            'VSAM BACKUP',
//            CLASS=A,MSGCLASS=X,
//            NOTIFY=&SYSUID
//*
//  SET HLQ=PROD.CUST.MASTER
//  SET BKPHLQ=PROD.CUST.BACKUP
//  SET BKPDATE=&LYYMMDD
//*
//*================================================================*
//*  FULL EXPORT BACKUP                                             *
//*================================================================*
//EXPORT   EXEC PGM=IDCAMS
//SYSPRINT DD SYSOUT=*
//EXPFILE  DD DSN=&BKPHLQ..DAILY(&BKPDATE),
//            DISP=(NEW,CATLG,DELETE),
//            UNIT=SYSDA,
//            SPACE=(CYL,(600,100),RLSE)
//SYSIN    DD *
  VERIFY DATASET(&HLQ..KSDS)

  EXPORT &HLQ..KSDS                       -
         OUTFILE(EXPFILE)                  -
         TEMPORARY

  IF LASTCC = 0                            -
    THEN                                   -
      LISTCAT ENTRIES(&HLQ..KSDS)          -
              ALL
/*
//*
//*================================================================*
//*  RECOVERY OPTION A: FULL IMPORT (UNCOMMENT TO USE)             *
//*  CAUTION: REPLACES ALL EXISTING DATA                            *
//*================================================================*
//*RECOVER EXEC PGM=IDCAMS
//*SYSPRINT DD SYSOUT=*
//*IMPFILE DD DSN=&BKPHLQ..DAILY(&BKPDATE),
//*           DISP=SHR
//*SYSIN   DD *
//* IMPORT INFILE(IMPFILE)                  -
//*        OUTDATASET(&HLQ..KSDS)           -
//*        OBJECTS(                          -
//*          (&HLQ..KSDS                    -
//*           NEWNAME(&HLQ..KSDS)))
//*
//*================================================================*
//*  RECOVERY OPTION B: PARTIAL REPRO BY KEY RANGE                  *
//*  USE FOR TARGETED RECOVERY OF SPECIFIC CUSTOMER RANGE           *
//*================================================================*
//*PARTIAL EXEC PGM=IDCAMS
//*SYSPRINT DD SYSOUT=*
//*SYSIN   DD *
//* REPRO INDATASET(&BKPHLQ..SEQBKP)       -
//*       OUTDATASET(&HLQ..KSDS)            -
//*       FROMKEY(1000000001)               -
//*       TOKEY(1000009999)                 -
//*       REPLACE
//
