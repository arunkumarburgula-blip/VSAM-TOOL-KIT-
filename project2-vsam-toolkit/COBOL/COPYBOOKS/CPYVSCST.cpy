      *================================================================*
      *  COPYBOOK: CPYVSCST                                             *
      *  DESC    : VSAM KSDS CUSTOMER MASTER RECORD LAYOUT              *
      *  RECSIZE : 400 BYTES (AVG) / 500 BYTES (MAX)                   *
      *  KEY     : WS-VS-CUST-ID (10 BYTES, OFFSET 0)                  *
      *================================================================*
       01  WS-VS-CUSTOMER-RECORD.
           05  WS-VS-CUST-ID              PIC X(10).
           05  WS-VS-CUST-NAME.
               10  WS-VS-CUST-LAST        PIC X(30).
               10  WS-VS-CUST-FIRST       PIC X(20).
               10  WS-VS-CUST-MI          PIC X(01).
           05  WS-VS-CUST-STATUS          PIC X(01).
               88  VS-CUST-ACTIVE          VALUE 'A'.
               88  VS-CUST-INACTIVE        VALUE 'I'.
               88  VS-CUST-CLOSED          VALUE 'C'.
           05  WS-VS-ACCT-NUMBER          PIC X(12).
           05  WS-VS-ACCT-TYPE            PIC X(02).
           05  WS-VS-ACCT-STATUS          PIC X(01).
           05  WS-VS-FINANCIAL.
               10  WS-VS-BALANCE          PIC S9(13)V99 COMP-3.
               10  WS-VS-AVAIL-BAL        PIC S9(13)V99 COMP-3.
               10  WS-VS-INT-RATE         PIC S9(03)V9(6) COMP-3.
               10  WS-VS-YTD-INT          PIC S9(11)V99 COMP-3.
               10  WS-VS-LAST-TXN-AMT     PIC S9(11)V99 COMP-3.
           05  WS-VS-DATES.
               10  WS-VS-OPEN-DATE        PIC X(10).
               10  WS-VS-LAST-ACTIVITY    PIC X(10).
               10  WS-VS-LAST-MAINT       PIC X(26).
           05  WS-VS-BRANCH-INFO.
               10  WS-VS-REGION-CD        PIC X(03).
               10  WS-VS-BRANCH-CD        PIC X(05).
               10  WS-VS-OFFICER-ID       PIC X(08).
           05  WS-VS-CONTACT.
               10  WS-VS-PHONE            PIC X(10).
               10  WS-VS-EMAIL            PIC X(40).
           05  WS-VS-ADDRESS.
               10  WS-VS-ADDR-LINE1       PIC X(30).
               10  WS-VS-ADDR-LINE2       PIC X(30).
               10  WS-VS-CITY             PIC X(20).
               10  WS-VS-STATE            PIC X(02).
               10  WS-VS-ZIP              PIC X(10).
           05  WS-VS-FILLER               PIC X(69).

      *------- VSAM FILE STATUS CODES -------*
       01  WS-VS-FILE-STATUS              PIC X(02).
           88  VS-FS-OK                    VALUE '00'.
           88  VS-FS-DUP-KEY              VALUE '22'.
           88  VS-FS-NOT-FOUND            VALUE '23'.
           88  VS-FS-BOUNDARY             VALUE '24'.
           88  VS-FS-FILE-NOT-OPEN        VALUE '35'.
           88  VS-FS-ALREADY-OPEN         VALUE '41'.
           88  VS-FS-LOGIC-ERROR          VALUE '92'.
           88  VS-FS-NO-SPACE             VALUE '24'.

      *------- FILE STATUS DECODE TABLE -------*
       01  WS-VS-STATUS-MSG               PIC X(40).
