      *================================================================*
      *  COPYBOOK: CPYVSLOG                                             *
      *  DESC    : RRDS TRANSACTION LOG RECORD LAYOUT                   *
      *  RECSIZE : 150 BYTES (FIXED - RRDS REQUIREMENT)                *
      *  KEY     : RELATIVE RECORD NUMBER (SYSTEM ASSIGNED)            *
      *================================================================*
       01  WS-VS-LOG-RECORD.
           05  WS-LOG-TXN-SEQ             PIC 9(09).
           05  WS-LOG-TIMESTAMP            PIC X(26).
           05  WS-LOG-TXN-TYPE             PIC X(02).
               88  LOG-TYPE-INSERT          VALUE 'IN'.
               88  LOG-TYPE-UPDATE          VALUE 'UP'.
               88  LOG-TYPE-DELETE          VALUE 'DL'.
               88  LOG-TYPE-READ            VALUE 'RD'.
               88  LOG-TYPE-BROWSE          VALUE 'BR'.
           05  WS-LOG-USER-ID              PIC X(08).
           05  WS-LOG-TERMINAL-ID          PIC X(04).
           05  WS-LOG-CUST-ID              PIC X(10).
           05  WS-LOG-ACCT-NUMBER          PIC X(12).
           05  WS-LOG-FIELD-CHANGED        PIC X(20).
           05  WS-LOG-OLD-VALUE            PIC X(20).
           05  WS-LOG-NEW-VALUE            PIC X(20).
           05  WS-LOG-RESPONSE-CODE        PIC 9(04).
           05  WS-LOG-FILLER               PIC X(15).
