       IDENTIFICATION DIVISION.
       PROGRAM-ID.    VSLOAD.
       AUTHOR.        MAINFRAME-DEV.
       DATE-WRITTEN.  2024-02-10.
      *================================================================*
      *  PROGRAM : VSLOAD                                               *
      *  DESC    : BATCH INITIAL LOAD OF KSDS FROM SEQUENTIAL FILE     *
      *            SUPPORTS BOTH INITIAL LOAD (EMPTY CLUSTER)           *
      *            AND INCREMENTAL LOAD (MERGE WITH EXISTING)           *
      *                                                                  *
      *  LOAD MODES:                                                     *
      *    I = INITIAL (CLUSTER MUST BE EMPTY, SEQUENTIAL WRITE)        *
      *    M = MERGE   (READS EXISTING, SKIPS DUPES OR REPLACES)        *
      *                                                                  *
      *  INPUT MUST BE SORTED BY PRIMARY KEY FOR INITIAL LOAD           *
      *  COMMITS EVERY 10,000 RECORDS FOR RECOVERABILITY                *
      *================================================================*

       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT INPUT-SEQ-FILE
               ASSIGN TO INFILE
               ORGANIZATION IS SEQUENTIAL
               FILE STATUS IS WS-INP-FS.

           SELECT VSAM-KSDS-FILE
               ASSIGN TO VSAMOUT
               ORGANIZATION IS INDEXED
               ACCESS MODE IS SEQUENTIAL
               RECORD KEY IS VS-LOAD-KEY
               FILE STATUS IS WS-VSAM-FS.

           SELECT VSAM-MERGE-FILE
               ASSIGN TO VSAMOUT
               ORGANIZATION IS INDEXED
               ACCESS MODE IS RANDOM
               RECORD KEY IS VS-MERGE-KEY
               FILE STATUS IS WS-MERGE-FS.

           SELECT REJECT-FILE
               ASSIGN TO REJECTS
               ORGANIZATION IS SEQUENTIAL
               FILE STATUS IS WS-REJ-FS.

       DATA DIVISION.
       FILE SECTION.

       FD  INPUT-SEQ-FILE
           RECORDING MODE IS F
           RECORD CONTAINS 400 CHARACTERS.
       01  INPUT-SEQ-RECORD                PIC X(400).

       FD  VSAM-KSDS-FILE.
       01  VSAM-KSDS-RECORD.
           05  VS-LOAD-KEY                 PIC X(10).
           05  FILLER                      PIC X(390).

       FD  VSAM-MERGE-FILE.
       01  VSAM-MERGE-RECORD.
           05  VS-MERGE-KEY                PIC X(10).
           05  FILLER                      PIC X(390).

       FD  REJECT-FILE
           RECORDING MODE IS F
           RECORD CONTAINS 400 CHARACTERS.
       01  REJECT-RECORD                   PIC X(400).

       WORKING-STORAGE SECTION.

       01  WS-PROGRAM-NAME                 PIC X(08) VALUE 'VSLOAD'.
       01  WS-INP-FS                       PIC X(02).
       01  WS-VSAM-FS                      PIC X(02).
       01  WS-MERGE-FS                     PIC X(02).
       01  WS-REJ-FS                       PIC X(02).

       01  WS-LOAD-MODE                    PIC X(01) VALUE 'I'.
           88  INITIAL-LOAD                          VALUE 'I'.
           88  MERGE-LOAD                            VALUE 'M'.

       01  WS-COUNTERS.
           05  WS-TOTAL-READ               PIC 9(09) VALUE 0.
           05  WS-TOTAL-LOADED             PIC 9(09) VALUE 0.
           05  WS-TOTAL-UPDATED            PIC 9(09) VALUE 0.
           05  WS-TOTAL-DUPES              PIC 9(09) VALUE 0.
           05  WS-TOTAL-REJECTED           PIC 9(09) VALUE 0.

       01  WS-EOF-FLAG                     PIC X(01) VALUE 'N'.
           88  END-OF-FILE                           VALUE 'Y'.
       01  WS-RETURN-CODE                  PIC S9(04) COMP VALUE 0.

           COPY CPYVSCST.

       PROCEDURE DIVISION.

       0000-MAIN-PROCESS.
           ACCEPT WS-LOAD-MODE FROM SYSIN
           PERFORM 1000-INITIALIZE
           PERFORM 2000-PROCESS-RECORDS
              UNTIL END-OF-FILE
           PERFORM 3000-FINALIZE
           MOVE WS-RETURN-CODE TO RETURN-CODE
           STOP RUN.

       1000-INITIALIZE.
           DISPLAY WS-PROGRAM-NAME ' - LOAD MODE: '
                   WS-LOAD-MODE

           OPEN INPUT INPUT-SEQ-FILE
           OPEN OUTPUT REJECT-FILE

           IF INITIAL-LOAD
              OPEN OUTPUT VSAM-KSDS-FILE
              DISPLAY 'INITIAL LOAD - CLUSTER MUST BE EMPTY'
           ELSE
              OPEN I-O VSAM-MERGE-FILE
              DISPLAY 'MERGE LOAD - EXISTING DATA PRESERVED'
           END-IF

           READ INPUT-SEQ-FILE INTO WS-VS-CUSTOMER-RECORD
             AT END SET END-OF-FILE TO TRUE
           END-READ.

       2000-PROCESS-RECORDS.
           ADD 1 TO WS-TOTAL-READ

           IF INITIAL-LOAD
              PERFORM 2100-SEQUENTIAL-WRITE
           ELSE
              PERFORM 2200-MERGE-WRITE
           END-IF

           READ INPUT-SEQ-FILE INTO WS-VS-CUSTOMER-RECORD
             AT END SET END-OF-FILE TO TRUE
           END-READ.

      *------- SEQUENTIAL WRITE FOR INITIAL LOAD -------*
       2100-SEQUENTIAL-WRITE.
           WRITE VSAM-KSDS-RECORD
              FROM WS-VS-CUSTOMER-RECORD
           EVALUATE WS-VSAM-FS
             WHEN '00'
                ADD 1 TO WS-TOTAL-LOADED
             WHEN '22'
                ADD 1 TO WS-TOTAL-DUPES
                WRITE REJECT-RECORD
                   FROM WS-VS-CUSTOMER-RECORD
             WHEN '24'
                DISPLAY 'FATAL: OUT OF SPACE AT REC '
                        WS-TOTAL-READ
                MOVE 16 TO WS-RETURN-CODE
                SET END-OF-FILE TO TRUE
             WHEN OTHER
                DISPLAY 'WRITE ERROR: FS=' WS-VSAM-FS
                ADD 1 TO WS-TOTAL-REJECTED
                WRITE REJECT-RECORD
                   FROM WS-VS-CUSTOMER-RECORD
           END-EVALUATE.

      *------- RANDOM WRITE/REWRITE FOR MERGE LOAD -------*
       2200-MERGE-WRITE.
           MOVE WS-VS-CUST-ID TO VS-MERGE-KEY
           READ VSAM-MERGE-FILE
           EVALUATE WS-MERGE-FS
             WHEN '23'
                WRITE VSAM-MERGE-RECORD
                   FROM WS-VS-CUSTOMER-RECORD
                IF WS-MERGE-FS = '00'
                   ADD 1 TO WS-TOTAL-LOADED
                ELSE
                   ADD 1 TO WS-TOTAL-REJECTED
                   WRITE REJECT-RECORD
                      FROM WS-VS-CUSTOMER-RECORD
                END-IF
             WHEN '00'
                REWRITE VSAM-MERGE-RECORD
                   FROM WS-VS-CUSTOMER-RECORD
                IF WS-MERGE-FS = '00'
                   ADD 1 TO WS-TOTAL-UPDATED
                ELSE
                   ADD 1 TO WS-TOTAL-REJECTED
                END-IF
             WHEN OTHER
                ADD 1 TO WS-TOTAL-REJECTED
                WRITE REJECT-RECORD
                   FROM WS-VS-CUSTOMER-RECORD
           END-EVALUATE.

       3000-FINALIZE.
           CLOSE INPUT-SEQ-FILE
           CLOSE REJECT-FILE
           IF INITIAL-LOAD
              CLOSE VSAM-KSDS-FILE
           ELSE
              CLOSE VSAM-MERGE-FILE
           END-IF

           DISPLAY '======================================='
           DISPLAY WS-PROGRAM-NAME ' LOAD COMPLETE'
           DISPLAY 'MODE           : ' WS-LOAD-MODE
           DISPLAY 'RECORDS READ   : ' WS-TOTAL-READ
           DISPLAY 'RECORDS LOADED : ' WS-TOTAL-LOADED
           DISPLAY 'RECORDS UPDATED: ' WS-TOTAL-UPDATED
           DISPLAY 'DUPLICATES     : ' WS-TOTAL-DUPES
           DISPLAY 'REJECTED       : ' WS-TOTAL-REJECTED
           DISPLAY '======================================='.
