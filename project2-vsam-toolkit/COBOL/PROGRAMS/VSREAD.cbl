       IDENTIFICATION DIVISION.
       PROGRAM-ID.    VSREAD.
       AUTHOR.        MAINFRAME-DEV.
       DATE-WRITTEN.  2024-02-10.
      *================================================================*
      *  PROGRAM : VSREAD                                               *
      *  DESC    : VSAM KSDS RANDOM READ VIA PRIMARY KEY AND AIX PATH  *
      *            DEMONSTRATES:                                        *
      *            - RANDOM READ BY PRIMARY KEY (CUSTOMER ID)           *
      *            - READ VIA ALTERNATE INDEX PATH (NAME/ACCOUNT)       *
      *            - FULL VSAM STATUS CODE HANDLING                     *
      *            - PRODUCTION ERROR LOGGING                           *
      *                                                                 *
      *  FILES:                                                         *
      *    CUSTMAST - KSDS BASE CLUSTER (PRIMARY KEY READ)             *
      *    NAMEPATH - AIX PATH FOR NAME LOOKUP                         *
      *    ACCTPATH - AIX PATH FOR ACCOUNT LOOKUP                      *
      *    INREQ    - INPUT REQUEST FILE (LOOKUP KEYS)                 *
      *    OUTFILE  - OUTPUT RESULTS                                    *
      *================================================================*

       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT CUST-MASTER-FILE
               ASSIGN TO CUSTMAST
               ORGANIZATION IS INDEXED
               ACCESS MODE IS RANDOM
               RECORD KEY IS VS-CUST-ID
               FILE STATUS IS WS-CUST-FS.

           SELECT NAME-PATH-FILE
               ASSIGN TO NAMEPATH
               ORGANIZATION IS INDEXED
               ACCESS MODE IS RANDOM
               RECORD KEY IS VS-NAME-KEY
               FILE STATUS IS WS-NAME-FS.

           SELECT ACCT-PATH-FILE
               ASSIGN TO ACCTPATH
               ORGANIZATION IS INDEXED
               ACCESS MODE IS RANDOM
               RECORD KEY IS VS-ACCT-KEY
               FILE STATUS IS WS-ACCT-FS.

           SELECT REQUEST-FILE
               ASSIGN TO INREQ
               ORGANIZATION IS SEQUENTIAL
               FILE STATUS IS WS-REQ-FS.

           SELECT OUTPUT-FILE
               ASSIGN TO OUTFILE
               ORGANIZATION IS SEQUENTIAL
               FILE STATUS IS WS-OUT-FS.

       DATA DIVISION.
       FILE SECTION.

       FD  CUST-MASTER-FILE.
       01  CUST-MASTER-RECORD.
           05  VS-CUST-ID                 PIC X(10).
           05  FILLER                     PIC X(390).

       FD  NAME-PATH-FILE.
       01  NAME-PATH-RECORD.
           05  FILLER                     PIC X(10).
           05  VS-NAME-KEY                PIC X(30).
           05  FILLER                     PIC X(360).

       FD  ACCT-PATH-FILE.
       01  ACCT-PATH-RECORD.
           05  FILLER                     PIC X(62).
           05  VS-ACCT-KEY                PIC X(12).
           05  FILLER                     PIC X(326).

       FD  REQUEST-FILE
           RECORDING MODE IS F
           RECORD CONTAINS 80 CHARACTERS.
       01  REQUEST-RECORD                  PIC X(80).

       FD  OUTPUT-FILE
           RECORDING MODE IS F
           RECORD CONTAINS 400 CHARACTERS.
       01  OUTPUT-RECORD                   PIC X(400).

       WORKING-STORAGE SECTION.

       01  WS-PROGRAM-NAME                 PIC X(08) VALUE 'VSREAD'.

      *------- FILE STATUS FIELDS -------*
       01  WS-CUST-FS                      PIC X(02).
       01  WS-NAME-FS                      PIC X(02).
       01  WS-ACCT-FS                      PIC X(02).
       01  WS-REQ-FS                       PIC X(02).
       01  WS-OUT-FS                       PIC X(02).

      *------- REQUEST RECORD LAYOUT -------*
       01  WS-REQUEST.
           05  WS-REQ-TYPE                 PIC X(01).
               88  REQ-BY-CUSTID            VALUE 'C'.
               88  REQ-BY-NAME              VALUE 'N'.
               88  REQ-BY-ACCTNUM           VALUE 'A'.
           05  WS-REQ-KEY                  PIC X(30).
           05  WS-REQ-FILLER               PIC X(49).

      *------- COUNTERS -------*
       01  WS-COUNTERS.
           05  WS-TOTAL-REQUESTS           PIC 9(07) VALUE 0.
           05  WS-FOUND-COUNT              PIC 9(07) VALUE 0.
           05  WS-NOT-FOUND-COUNT          PIC 9(07) VALUE 0.
           05  WS-ERROR-COUNT              PIC 9(07) VALUE 0.

       01  WS-EOF-FLAG                     PIC X(01) VALUE 'N'.
           88  END-OF-FILE                           VALUE 'Y'.
       01  WS-RETURN-CODE                  PIC S9(04) COMP VALUE 0.

           COPY CPYVSCST.

       PROCEDURE DIVISION.

       0000-MAIN-PROCESS.
           PERFORM 1000-INITIALIZE
           PERFORM 2000-PROCESS-REQUESTS
              UNTIL END-OF-FILE
           PERFORM 3000-FINALIZE
           MOVE WS-RETURN-CODE TO RETURN-CODE
           STOP RUN.

       1000-INITIALIZE.
           DISPLAY WS-PROGRAM-NAME ' - VSAM READ STARTED'
           OPEN INPUT  CUST-MASTER-FILE
           PERFORM 9000-CHECK-CUST-STATUS
           OPEN INPUT  NAME-PATH-FILE
           OPEN INPUT  ACCT-PATH-FILE
           OPEN INPUT  REQUEST-FILE
           OPEN OUTPUT OUTPUT-FILE
           READ REQUEST-FILE INTO WS-REQUEST
             AT END SET END-OF-FILE TO TRUE
           END-READ.

       2000-PROCESS-REQUESTS.
           ADD 1 TO WS-TOTAL-REQUESTS

           EVALUATE TRUE
             WHEN REQ-BY-CUSTID
                PERFORM 2100-READ-BY-CUSTID
             WHEN REQ-BY-NAME
                PERFORM 2200-READ-BY-NAME
             WHEN REQ-BY-ACCTNUM
                PERFORM 2300-READ-BY-ACCTNUM
             WHEN OTHER
                ADD 1 TO WS-ERROR-COUNT
                DISPLAY 'INVALID REQUEST TYPE: '
                        WS-REQ-TYPE
           END-EVALUATE

           READ REQUEST-FILE INTO WS-REQUEST
             AT END SET END-OF-FILE TO TRUE
           END-READ.

      *================================================================*
      *  2100 - READ BY PRIMARY KEY (CUSTOMER ID)                      *
      *================================================================*
       2100-READ-BY-CUSTID.
           MOVE WS-REQ-KEY(1:10) TO VS-CUST-ID
           READ CUST-MASTER-FILE
              INTO WS-VS-CUSTOMER-RECORD
           EVALUATE WS-CUST-FS
             WHEN '00'
                ADD 1 TO WS-FOUND-COUNT
                WRITE OUTPUT-RECORD
                   FROM WS-VS-CUSTOMER-RECORD
             WHEN '23'
                ADD 1 TO WS-NOT-FOUND-COUNT
                DISPLAY 'CUSTID NOT FOUND: '
                        WS-REQ-KEY(1:10)
             WHEN OTHER
                ADD 1 TO WS-ERROR-COUNT
                PERFORM 9100-DECODE-STATUS
           END-EVALUATE.

      *================================================================*
      *  2200 - READ VIA NAME ALTERNATE INDEX PATH                     *
      *================================================================*
       2200-READ-BY-NAME.
           MOVE WS-REQ-KEY(1:30) TO VS-NAME-KEY
           READ NAME-PATH-FILE
              INTO WS-VS-CUSTOMER-RECORD
           EVALUATE WS-NAME-FS
             WHEN '00'
                ADD 1 TO WS-FOUND-COUNT
                WRITE OUTPUT-RECORD
                   FROM WS-VS-CUSTOMER-RECORD
             WHEN '02'
                ADD 1 TO WS-FOUND-COUNT
                WRITE OUTPUT-RECORD
                   FROM WS-VS-CUSTOMER-RECORD
                DISPLAY 'NOTE: DUPLICATE NAME KEY - '
                        'FIRST MATCH RETURNED'
             WHEN '23'
                ADD 1 TO WS-NOT-FOUND-COUNT
             WHEN OTHER
                ADD 1 TO WS-ERROR-COUNT
                MOVE WS-NAME-FS TO WS-VS-FILE-STATUS
                PERFORM 9100-DECODE-STATUS
           END-EVALUATE.

      *================================================================*
      *  2300 - READ VIA ACCOUNT NUMBER ALTERNATE INDEX PATH           *
      *================================================================*
       2300-READ-BY-ACCTNUM.
           MOVE WS-REQ-KEY(1:12) TO VS-ACCT-KEY
           READ ACCT-PATH-FILE
              INTO WS-VS-CUSTOMER-RECORD
           EVALUATE WS-ACCT-FS
             WHEN '00'
                ADD 1 TO WS-FOUND-COUNT
                WRITE OUTPUT-RECORD
                   FROM WS-VS-CUSTOMER-RECORD
             WHEN '23'
                ADD 1 TO WS-NOT-FOUND-COUNT
             WHEN OTHER
                ADD 1 TO WS-ERROR-COUNT
                MOVE WS-ACCT-FS TO WS-VS-FILE-STATUS
                PERFORM 9100-DECODE-STATUS
           END-EVALUATE.

       3000-FINALIZE.
           CLOSE CUST-MASTER-FILE
           CLOSE NAME-PATH-FILE
           CLOSE ACCT-PATH-FILE
           CLOSE REQUEST-FILE
           CLOSE OUTPUT-FILE

           DISPLAY '======================================='
           DISPLAY WS-PROGRAM-NAME ' COMPLETE'
           DISPLAY 'TOTAL REQUESTS : ' WS-TOTAL-REQUESTS
           DISPLAY 'FOUND          : ' WS-FOUND-COUNT
           DISPLAY 'NOT FOUND      : ' WS-NOT-FOUND-COUNT
           DISPLAY 'ERRORS         : ' WS-ERROR-COUNT
           DISPLAY '======================================='.

      *================================================================*
      *  9000 - CHECK FILE STATUS AFTER OPEN                           *
      *================================================================*
       9000-CHECK-CUST-STATUS.
           IF WS-CUST-FS NOT = '00'
              AND WS-CUST-FS NOT = '97'
              DISPLAY 'FATAL: CANNOT OPEN CUSTMAST FS='
                      WS-CUST-FS
              MOVE 16 TO WS-RETURN-CODE
              STOP RUN
           END-IF
           IF WS-CUST-FS = '97'
              DISPLAY 'WARNING: VSAM IMPLICIT VERIFY '
                      'PERFORMED ON OPEN'
           END-IF.

      *================================================================*
      *  9100 - VSAM FILE STATUS DECODER                               *
      *================================================================*
       9100-DECODE-STATUS.
           EVALUATE WS-VS-FILE-STATUS
             WHEN '00'
                MOVE 'SUCCESS'
                   TO WS-VS-STATUS-MSG
             WHEN '02'
                MOVE 'DUPLICATE KEY (NON-UNIQUE AIX)'
                   TO WS-VS-STATUS-MSG
             WHEN '22'
                MOVE 'DUPLICATE PRIMARY KEY ON WRITE'
                   TO WS-VS-STATUS-MSG
             WHEN '23'
                MOVE 'RECORD NOT FOUND'
                   TO WS-VS-STATUS-MSG
             WHEN '24'
                MOVE 'BOUNDARY VIOLATION / OUT OF SPACE'
                   TO WS-VS-STATUS-MSG
             WHEN '35'
                MOVE 'FILE NOT FOUND IN CATALOG'
                   TO WS-VS-STATUS-MSG
             WHEN '39'
                MOVE 'FILE ATTRIBUTES MISMATCH'
                   TO WS-VS-STATUS-MSG
             WHEN '41'
                MOVE 'FILE ALREADY OPEN'
                   TO WS-VS-STATUS-MSG
             WHEN '42'
                MOVE 'FILE ALREADY CLOSED'
                   TO WS-VS-STATUS-MSG
             WHEN '46'
                MOVE 'READ AFTER END OF FILE'
                   TO WS-VS-STATUS-MSG
             WHEN '47'
                MOVE 'READ ON FILE NOT OPENED INPUT/IO'
                   TO WS-VS-STATUS-MSG
             WHEN '92'
                MOVE 'LOGIC ERROR - CHECK ACCESS MODE'
                   TO WS-VS-STATUS-MSG
             WHEN '93'
                MOVE 'RESOURCE NOT AVAILABLE'
                   TO WS-VS-STATUS-MSG
             WHEN OTHER
                MOVE 'UNKNOWN STATUS CODE'
                   TO WS-VS-STATUS-MSG
           END-EVALUATE
           DISPLAY 'VSAM STATUS: ' WS-VS-FILE-STATUS
                   ' - ' WS-VS-STATUS-MSG.
