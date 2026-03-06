       IDENTIFICATION DIVISION.
       PROGRAM-ID.    VSBRWS.
       AUTHOR.        MAINFRAME-DEV.
       DATE-WRITTEN.  2024-02-10.
      *================================================================*
      *  PROGRAM : VSBRWS                                               *
      *  DESC    : VSAM KSDS BROWSE (SEQUENTIAL READ) WITH START       *
      *            DEMONSTRATES DYNAMIC ACCESS MODE WITH:               *
      *            - START/READNEXT FORWARD BROWSE                      *
      *            - GENERIC KEY POSITIONING (PARTIAL KEY)              *
      *            - BROWSE WITH SKIP (EVERY NTH RECORD)               *
      *            - RECORD COUNT LIMITING                              *
      *                                                                  *
      *  PARAMETERS (VIA PARM):                                         *
      *    START-KEY  - POSITION TO BEGIN BROWSE (PARTIAL OK)           *
      *    MAX-RECS   - MAXIMUM RECORDS TO RETRIEVE                     *
      *    SKIP-COUNT - SKIP INTERVAL (1=EVERY REC, 5=EVERY 5TH)       *
      *================================================================*

       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT CUST-MASTER-FILE
               ASSIGN TO CUSTMAST
               ORGANIZATION IS INDEXED
               ACCESS MODE IS DYNAMIC
               RECORD KEY IS VS-BRW-KEY
               FILE STATUS IS WS-BRW-FS.

           SELECT OUTPUT-FILE
               ASSIGN TO OUTFILE
               ORGANIZATION IS SEQUENTIAL
               FILE STATUS IS WS-OUT-FS.

       DATA DIVISION.
       FILE SECTION.

       FD  CUST-MASTER-FILE.
       01  CUST-MASTER-RECORD.
           05  VS-BRW-KEY                  PIC X(10).
           05  FILLER                      PIC X(390).

       FD  OUTPUT-FILE
           RECORDING MODE IS F
           RECORD CONTAINS 400 CHARACTERS.
       01  OUTPUT-RECORD                   PIC X(400).

       WORKING-STORAGE SECTION.

       01  WS-PROGRAM-NAME                 PIC X(08) VALUE 'VSBRWS'.
       01  WS-BRW-FS                       PIC X(02).
       01  WS-OUT-FS                       PIC X(02).

      *------- BROWSE PARAMETERS -------*
       01  WS-PARM-DATA.
           05  WS-START-KEY                PIC X(10).
           05  WS-MAX-RECS                 PIC 9(07) VALUE 1000.
           05  WS-SKIP-COUNT               PIC 9(03) VALUE 1.

      *------- BROWSE STATE -------*
       01  WS-BROWSE-ACTIVE                PIC X(01) VALUE 'N'.
           88  BROWSE-IS-ACTIVE                      VALUE 'Y'.
       01  WS-RECORDS-RETRIEVED            PIC 9(07) VALUE 0.
       01  WS-RECORDS-SKIPPED              PIC 9(07) VALUE 0.
       01  WS-SKIP-COUNTER                 PIC 9(03) VALUE 0.
       01  WS-DONE-FLAG                    PIC X(01) VALUE 'N'.
           88  BROWSE-DONE                           VALUE 'Y'.
       01  WS-RETURN-CODE                  PIC S9(04) COMP VALUE 0.

           COPY CPYVSCST.

       PROCEDURE DIVISION.

       0000-MAIN-PROCESS.
           PERFORM 1000-INITIALIZE
           PERFORM 2000-START-BROWSE
           IF NOT BROWSE-DONE
              PERFORM 3000-READ-NEXT
                 UNTIL BROWSE-DONE
           END-IF
           PERFORM 4000-FINALIZE
           MOVE WS-RETURN-CODE TO RETURN-CODE
           STOP RUN.

       1000-INITIALIZE.
           DISPLAY WS-PROGRAM-NAME ' - BROWSE STARTED'
           DISPLAY 'START KEY : ' WS-START-KEY
           DISPLAY 'MAX RECS  : ' WS-MAX-RECS
           DISPLAY 'SKIP      : ' WS-SKIP-COUNT
           OPEN INPUT  CUST-MASTER-FILE
           OPEN OUTPUT OUTPUT-FILE.

      *================================================================*
      *  2000 - POSITION CURSOR VIA START (GENERIC KEY SUPPORTED)      *
      *  START WITH GENERIC KEY LENGTH ALLOWS PARTIAL KEY MATCHING     *
      *  E.G. START KEY '100' POSITIONS AT FIRST KEY STARTING '100'    *
      *================================================================*
       2000-START-BROWSE.
           MOVE WS-START-KEY TO VS-BRW-KEY

           START CUST-MASTER-FILE
              KEY IS NOT LESS THAN VS-BRW-KEY

           EVALUATE WS-BRW-FS
             WHEN '00'
                MOVE 'Y' TO WS-BROWSE-ACTIVE
                DISPLAY 'BROWSE POSITIONED SUCCESSFULLY'
             WHEN '23'
                DISPLAY 'NO RECORDS AT OR AFTER KEY: '
                        WS-START-KEY
                SET BROWSE-DONE TO TRUE
             WHEN OTHER
                DISPLAY 'START ERROR: FS=' WS-BRW-FS
                MOVE 12 TO WS-RETURN-CODE
                SET BROWSE-DONE TO TRUE
           END-EVALUATE.

      *================================================================*
      *  3000 - READ NEXT WITH SKIP LOGIC                              *
      *================================================================*
       3000-READ-NEXT.
           READ CUST-MASTER-FILE NEXT
              INTO WS-VS-CUSTOMER-RECORD

           EVALUATE WS-BRW-FS
             WHEN '00'
                ADD 1 TO WS-SKIP-COUNTER
                IF WS-SKIP-COUNTER >= WS-SKIP-COUNT
                   WRITE OUTPUT-RECORD
                      FROM WS-VS-CUSTOMER-RECORD
                   ADD 1 TO WS-RECORDS-RETRIEVED
                   MOVE 0 TO WS-SKIP-COUNTER
                ELSE
                   ADD 1 TO WS-RECORDS-SKIPPED
                END-IF
                IF WS-RECORDS-RETRIEVED >= WS-MAX-RECS
                   SET BROWSE-DONE TO TRUE
                   DISPLAY 'MAX RECORDS REACHED'
                END-IF
             WHEN '10'
                SET BROWSE-DONE TO TRUE
                DISPLAY 'END OF FILE REACHED'
             WHEN OTHER
                DISPLAY 'READNEXT ERROR: FS=' WS-BRW-FS
                SET BROWSE-DONE TO TRUE
                MOVE 8 TO WS-RETURN-CODE
           END-EVALUATE.

       4000-FINALIZE.
           CLOSE CUST-MASTER-FILE
           CLOSE OUTPUT-FILE

           DISPLAY '======================================='
           DISPLAY WS-PROGRAM-NAME ' BROWSE COMPLETE'
           DISPLAY 'RECORDS RETRIEVED: '
                   WS-RECORDS-RETRIEVED
           DISPLAY 'RECORDS SKIPPED  : '
                   WS-RECORDS-SKIPPED
           DISPLAY '======================================='.
