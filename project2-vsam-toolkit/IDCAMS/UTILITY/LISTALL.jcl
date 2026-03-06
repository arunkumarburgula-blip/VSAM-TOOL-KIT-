//*================================================================*
//*  MEMBER  : LISTALL                                              *
//*  DESC    : COMPREHENSIVE VSAM HEALTH CHECK                      *
//*            LISTS ALL CLUSTERS WITH SPLIT ANALYSIS               *
//*            USE OUTPUT WITH VSSTATS PROGRAM FOR AUTOMATION        *
//*================================================================*
//VSLIST   JOB (ACCT001,'VSAM-TK'),
//            'VSAM HEALTH CHK',
//            CLASS=A,MSGCLASS=X,
//            NOTIFY=&SYSUID
//*
//*------- STEP1: LIST ALL VSAM CLUSTERS -------*
//STEP010  EXEC PGM=IDCAMS
//SYSPRINT DD DSN=&&LISTOUT,
//            DISP=(NEW,PASS),
//            UNIT=SYSDA,
//            SPACE=(CYL,(10,5)),
//            DCB=(RECFM=FBA,LRECL=133,BLKSIZE=0)
//SYSIN    DD *
  LISTCAT ENTRIES(PROD.CUST.MASTER.KSDS)  -
          ALL

  LISTCAT ENTRIES(PROD.CUST.NAME.AIX)     -
          ALL

  LISTCAT ENTRIES(PROD.CUST.ACCT.AIX)     -
          ALL

  LISTCAT ENTRIES(PROD.TXN.LOG.RRDS)      -
          ALL
/*
//*
//*------- STEP2: ANALYZE SPLITS VIA VSSTATS PROGRAM -------*
//STEP020  EXEC PGM=VSSTATS
//STEPLIB  DD DSN=PROD.BATCH.LOADLIB,DISP=SHR
//LISTIN   DD DSN=&&LISTOUT,DISP=(OLD,DELETE)
//RPTOUT   DD SYSOUT=*
//SYSOUT   DD SYSOUT=*
//*
//*------- STEP3: VERIFY ALL CLUSTERS -------*
//STEP030  EXEC PGM=IDCAMS
//SYSPRINT DD SYSOUT=*
//SYSIN    DD *
  VERIFY DATASET(PROD.CUST.MASTER.KSDS)
  VERIFY DATASET(PROD.CUST.NAME.AIX)
  VERIFY DATASET(PROD.CUST.ACCT.AIX)
  VERIFY DATASET(PROD.TXN.LOG.RRDS)
/*
//
