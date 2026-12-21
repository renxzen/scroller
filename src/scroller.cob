       >>SOURCE FORMAT IS FREE
       IDENTIFICATION DIVISION.
       PROGRAM-ID. SCROLLER.
      *> AUTHOR: Enterprise Mainframe Modernization Team
      *>****************************************************************
      *> SCROLLER - Enterprise Image Gallery Generator (COBOL Edition)
      *>
      *> Rewritten from Rust into COBOL for maximum mainframe stability,
      *> zero borrow-checker anxiety, and 60+ years of battle-testing.
      *>****************************************************************

       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       SOURCE-COMPUTER. ANY-MAINFRAME.
       OBJECT-COMPUTER. ANY-MAINFRAME.

       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT ENTRY-FILE ASSIGN TO WS-TMP-LIST-PATH
               ORGANIZATION IS LINE SEQUENTIAL
               FILE STATUS IS WS-FILE-STATUS.

           SELECT ASSET-FILE ASSIGN TO WS-ASSET-PATH
               ORGANIZATION IS LINE SEQUENTIAL
               FILE STATUS IS WS-ASSET-STATUS.

           SELECT HTML-FILE ASSIGN TO WS-VIEWER-PATH
               ORGANIZATION IS LINE SEQUENTIAL
               FILE STATUS IS WS-OUT-STATUS.

           SELECT PATH-FILE ASSIGN TO WS-TMP-DIR-PATH
               ORGANIZATION IS LINE SEQUENTIAL
               FILE STATUS IS WS-DIR-STATUS.

       DATA DIVISION.
       FILE SECTION.
       FD  ENTRY-FILE.
       01  ENTRY-REC                  PIC X(4096).

       FD  ASSET-FILE.
       01  ASSET-REC                  PIC X(8192).

       FD  HTML-FILE.
       01  HTML-REC                   PIC X(16384).

       FD  PATH-FILE.
       01  PATH-REC                   PIC X(4096).

       WORKING-STORAGE SECTION.
       01  WS-CONSTANTS.
           05 C-MAX-IMAGES            PIC 9(5) VALUE 5000.
           05 C-SLEEP-NS              PIC 9(18) VALUE 45000000000.
           05 C-VIEWER-NAME           PIC X(19)
              VALUE ".scroller_view.html".
           05 C-NL                    PIC X VALUE X"0A".

       01  WS-FILE-STATUSES.
           05 WS-FILE-STATUS          PIC XX VALUE "00".
           05 WS-ASSET-STATUS         PIC XX VALUE "00".
           05 WS-OUT-STATUS           PIC XX VALUE "00".
           05 WS-DIR-STATUS           PIC XX VALUE "00".
           05 WS-EOF                  PIC X VALUE "N".
              88 END-OF-FILE          VALUE "Y".
              88 NOT-EOF              VALUE "N".

       01  WS-CLI-ARGS.
           05 WS-ARG-COUNT            PIC 9(4) COMP VALUE 0.
           05 WS-ARG1                 PIC X(1024) VALUE SPACES.
           05 WS-ARG2                 PIC X(4096) VALUE SPACES.
           05 WS-EXE-PATH             PIC X(4096) VALUE SPACES.
           05 WS-NAUTILUS-PATHS       PIC X(4096) VALUE SPACES.
           05 WS-NAUTILUS-FIRST       PIC X(4096) VALUE SPACES.
           05 WS-PID-STR              PIC X(32) VALUE SPACES.
           05 WS-UNAME                PIC X(64) VALUE SPACES.

       01  WS-PATHS.
           05 WS-RAW-DIR              PIC X(4096) VALUE SPACES.
           05 WS-CWD                  PIC X(4096) VALUE SPACES.
           05 WS-CWD-LEN              PIC 9(5) COMP VALUE 0.
           05 WS-DIR-NAME             PIC X(1024) VALUE SPACES.
           05 WS-DIR-NAME-LEN         PIC 9(5) COMP VALUE 0.
           05 WS-VIEWER-PATH          PIC X(4096) VALUE SPACES.
           05 WS-TMP-DIR-PATH         PIC X(256) VALUE SPACES.
           05 WS-TMP-LIST-PATH        PIC X(256) VALUE SPACES.
           05 WS-TMP-UNAME-PATH       PIC X(256) VALUE SPACES.
           05 WS-ASSET-PATH           PIC X(4096) VALUE SPACES.
           05 WS-CMD                  PIC X(8192) VALUE SPACES.
           05 WS-CMD2                 PIC X(8192) VALUE SPACES.
           05 WS-TIME-STR             PIC 9(8) VALUE 0.
           05 WS-CMD-RC               PIC S9(9) COMP VALUE 0.
           05 WS-ESC-SHELL-IN         PIC X(4096) VALUE SPACES.
           05 WS-ESC-SHELL-OUT        PIC X(8192) VALUE SPACES.

       01  WS-IMG-TABLE.
           05 WS-IMG-COUNT            PIC 9(5) COMP VALUE 0.
           05 WS-IMG-ENTRY OCCURS 5000 TIMES.
              10 WS-IMG-REL           PIC X(512).
              10 WS-IMG-REL-LEN       PIC 9(4) COMP.
              10 WS-IMG-SIZE          PIC 9(12) COMP.
              10 WS-IMG-SIZE-STR      PIC X(32).

       01  WS-TEMP-ENTRY.
           05 WS-TMP-REL              PIC X(512).
           05 WS-TMP-REL-LEN          PIC 9(4) COMP.
           05 WS-TMP-SIZE             PIC 9(12) COMP.
           05 WS-TMP-SIZE-STR         PIC X(32).

       01  WS-PARSE-WORK.
           05 WS-PARSED-SIZE-STR      PIC X(32) VALUE SPACES.
           05 WS-PARSED-NAME          PIC X(512) VALUE SPACES.
           05 WS-EXT                  PIC X(32) VALUE SPACES.
           05 WS-EXT-LEN              PIC 9(4) COMP VALUE 0.
           05 WS-IS-IMAGE-FLAG        PIC X VALUE "N".
              88 IS-IMAGE             VALUE "Y".
              88 NOT-IMAGE            VALUE "N".
           05 WS-DOT-POS              PIC 9(4) COMP VALUE 0.
           05 WS-SLASH-POS            PIC 9(4) COMP VALUE 0.
           05 WS-TAB-POS              PIC 9(4) COMP VALUE 0.
           05 WS-LINE-LEN             PIC 9(5) COMP VALUE 0.

       01  WS-SIZE-WORK.
           05 WS-SIZE-BYTES           PIC 9(12) COMP VALUE 0.
           05 WS-SIZE-FLOAT           COMP-2 VALUE 0.
           05 WS-SIZE-DISP-INT        PIC Z(11)9.
           05 WS-SIZE-DISP-DEC        PIC Z(6)9.9.

       01  WS-SORT-WORK.
           05 WS-I                    PIC 9(5) COMP VALUE 0.
           05 WS-J                    PIC 9(5) COMP VALUE 0.
           05 WS-GAP                  PIC 9(5) COMP VALUE 0.
           05 WS-CMP-A                PIC X(512) VALUE SPACES.
           05 WS-CMP-A-LEN            PIC 9(4) COMP VALUE 0.
           05 WS-CMP-B                PIC X(512) VALUE SPACES.
           05 WS-CMP-B-LEN            PIC 9(4) COMP VALUE 0.
           05 WS-CMP-RESULT           PIC S9(4) COMP VALUE 0.
           05 WS-PA                   PIC 9(4) COMP VALUE 0.
           05 WS-PB                   PIC 9(4) COMP VALUE 0.
           05 WS-NA                   PIC 9(4) COMP VALUE 0.
           05 WS-NB                   PIC 9(4) COMP VALUE 0.
           05 WS-CA                   PIC X VALUE SPACE.
           05 WS-CB                   PIC X VALUE SPACE.
           05 WS-CA-LOW               PIC X VALUE SPACE.
           05 WS-CB-LOW               PIC X VALUE SPACE.
           05 WS-ZA                   PIC 9(4) COMP VALUE 0.
           05 WS-ZB                   PIC 9(4) COMP VALUE 0.
           05 WS-SA                   PIC 9(4) COMP VALUE 0.
           05 WS-SB                   PIC 9(4) COMP VALUE 0.
           05 WS-LA                   PIC 9(4) COMP VALUE 0.
           05 WS-LB                   PIC 9(4) COMP VALUE 0.
           05 WS-K                    PIC 9(4) COMP VALUE 0.
           05 WS-DC                   PIC 9(4) COMP VALUE 0.
           05 WS-DIGIT-CMP            PIC S9(4) COMP VALUE 0.
           05 WS-SWAP-FLAG            PIC X VALUE "N".

       01  WS-ESC-WORK.
           05 WS-ESC-IN               PIC X(4096) VALUE SPACES.
           05 WS-ESC-IN-LEN           PIC 9(5) COMP VALUE 0.
           05 WS-ESC-OUT              PIC X(16384) VALUE SPACES.
           05 WS-ESC-OUT-LEN          PIC 9(5) COMP VALUE 0.
           05 WS-ESC-IDX              PIC 9(5) COMP VALUE 0.
           05 WS-ESC-CH               PIC X VALUE SPACE.
           05 WS-ABS-PATH             PIC X(4096) VALUE SPACES.
           05 WS-DIR-NAME-HTML        PIC X(4096) VALUE SPACES.
           05 WS-DIR-PATH-HTML        PIC X(8192) VALUE SPACES.
           05 WS-REL-HTML             PIC X(2048) VALUE SPACES.
           05 WS-ABS-HTML             PIC X(8192) VALUE SPACES.
           05 WS-REL-JSON             PIC X(2048) VALUE SPACES.
           05 WS-COUNT-STR            PIC Z(4)9.
           05 WS-IDX0-STR             PIC Z(4)9.
           05 WS-IDX1-STR             PIC Z(4)9.
           05 WS-IDX0                 PIC 9(5) COMP VALUE 0.
           05 WS-TRIM-IDX             PIC 9(5) COMP VALUE 0.

       01  WS-ASSET-SEARCH.
           05 WS-EXE-DIR              PIC X(4096) VALUE SPACES.
           05 WS-ASSET-BASE           PIC X(4096) VALUE SPACES.
           05 WS-ASSET-NAME           PIC X(64) VALUE SPACES.

       01  WS-CLEANUP-RC              PIC S9(9) COMP VALUE 0.

       PROCEDURE DIVISION.
       MAIN-PARAGRAPH.
           ACCEPT WS-ARG-COUNT FROM ARGUMENT-NUMBER
           IF WS-ARG-COUNT >= 1
               ACCEPT WS-ARG1 FROM ARGUMENT-VALUE
           END-IF
           IF WS-ARG1 = "--cleanup-after"
               IF WS-ARG-COUNT < 2
                   DISPLAY "--cleanup-after requires a path"
                       UPON SYSERR
                   MOVE 1 TO RETURN-CODE
                   STOP RUN
               END-IF
               ACCEPT WS-ARG2 FROM ARGUMENT-VALUE
               PERFORM CLEANUP-AFTER-MODE
               STOP RUN
           END-IF

           PERFORM GET-EXE-PATH
           PERFORM BUILD-TEMP-FILENAMES
           PERFORM RESOLVE-CWD
           PERFORM COLLECT-IMAGES

           IF WS-IMG-COUNT = 0
               DISPLAY "No images found in the current directory."
                   UPON SYSERR
               PERFORM CLEANUP-TEMP-FILES
               MOVE 1 TO RETURN-CODE
               STOP RUN
           END-IF

           PERFORM SORT-IMAGES-NATURAL
           PERFORM RENDER-HTML
           PERFORM CLEANUP-TEMP-FILES
           PERFORM OPEN-IN-BROWSER
           PERFORM SPAWN-CLEANUP-PROCESS

           MOVE 0 TO RETURN-CODE
           STOP RUN.

       CLEANUP-AFTER-MODE.
           CALL "CBL_OC_NANOSLEEP" USING C-SLEEP-NS
           CALL "CBL_DELETE_FILE" USING WS-ARG2
               RETURNING WS-CLEANUP-RC
           CONTINUE.

       GET-EXE-PATH.
           MOVE SPACES TO WS-EXE-PATH
           DISPLAY 0 UPON ARGUMENT-NUMBER
           ACCEPT WS-EXE-PATH FROM ARGUMENT-VALUE
           PERFORM RESOLVE-EXE-DIR.

       RESOLVE-EXE-DIR.
           MOVE SPACES TO WS-EXE-DIR
           MOVE 0 TO WS-SLASH-POS
           COMPUTE WS-LINE-LEN = FUNCTION LENGTH(
               FUNCTION TRIM(WS-EXE-PATH TRAILING))
           PERFORM VARYING WS-I FROM WS-LINE-LEN BY -1
               UNTIL WS-I = 0 OR WS-SLASH-POS > 0
               IF WS-EXE-PATH(WS-I:1) = "/"
                   MOVE WS-I TO WS-SLASH-POS
               END-IF
           END-PERFORM
           IF WS-SLASH-POS > 1
               COMPUTE WS-TRIM-IDX = WS-SLASH-POS - 1
               MOVE WS-EXE-PATH(1:WS-TRIM-IDX) TO WS-EXE-DIR
           ELSE
               MOVE "." TO WS-EXE-DIR
           END-IF.

       BUILD-TEMP-FILENAMES.
           ACCEPT WS-TIME-STR FROM TIME
           MOVE SPACES TO WS-TMP-DIR-PATH
           MOVE SPACES TO WS-TMP-LIST-PATH
           MOVE SPACES TO WS-TMP-UNAME-PATH
           STRING "/tmp/scroller_dir_" WS-TIME-STR ".tmp"
               DELIMITED BY SIZE INTO WS-TMP-DIR-PATH
           STRING "/tmp/scroller_list_" WS-TIME-STR ".tmp"
               DELIMITED BY SIZE INTO WS-TMP-LIST-PATH
           STRING "/tmp/scroller_uname_" WS-TIME-STR ".tmp"
               DELIMITED BY SIZE INTO WS-TMP-UNAME-PATH.

       RESOLVE-CWD.
           MOVE SPACES TO WS-NAUTILUS-PATHS
           ACCEPT WS-NAUTILUS-PATHS
               FROM ENVIRONMENT "NAUTILUS_SCRIPT_SELECTED_FILE_PATHS"
           MOVE SPACES TO WS-NAUTILUS-FIRST
           UNSTRING WS-NAUTILUS-PATHS DELIMITED BY C-NL
               INTO WS-NAUTILUS-FIRST
           END-UNSTRING

           MOVE SPACES TO WS-RAW-DIR
           IF FUNCTION TRIM(WS-NAUTILUS-FIRST) NOT = SPACES
               MOVE FUNCTION TRIM(WS-NAUTILUS-FIRST) TO WS-ESC-SHELL-IN
               PERFORM SHELL-ESCAPE
               MOVE SPACES TO WS-CMD
               STRING "test -d " DELIMITED BY SIZE
                   FUNCTION TRIM(WS-ESC-SHELL-OUT TRAILING)
                   DELIMITED BY SIZE
                   INTO WS-CMD
               CALL "SYSTEM" USING WS-CMD RETURNING WS-CMD-RC
               IF WS-CMD-RC = 0
                   MOVE FUNCTION TRIM(WS-NAUTILUS-FIRST) TO WS-RAW-DIR
               END-IF
           END-IF

           IF WS-RAW-DIR = SPACES
               MOVE "." TO WS-RAW-DIR
           END-IF

           MOVE WS-RAW-DIR TO WS-ESC-SHELL-IN
           PERFORM SHELL-ESCAPE
           MOVE SPACES TO WS-CMD
           STRING "cd " DELIMITED BY SIZE
               FUNCTION TRIM(WS-ESC-SHELL-OUT TRAILING)
               DELIMITED BY SIZE
               " && pwd -P > " DELIMITED BY SIZE
               FUNCTION TRIM(WS-TMP-DIR-PATH TRAILING)
               DELIMITED BY SIZE
               INTO WS-CMD
           CALL "SYSTEM" USING WS-CMD RETURNING WS-CMD-RC
           IF WS-CMD-RC NOT = 0
               DISPLAY "Error resolving directory." UPON SYSERR
               PERFORM CLEANUP-TEMP-FILES
               MOVE 1 TO RETURN-CODE
               STOP RUN
           END-IF

           MOVE SPACES TO WS-CWD
           OPEN INPUT PATH-FILE
           IF WS-DIR-STATUS NOT = "00"
               DISPLAY "Error reading resolved directory." UPON SYSERR
               MOVE 1 TO RETURN-CODE
               STOP RUN
           END-IF
           READ PATH-FILE INTO WS-CWD
               AT END MOVE SPACES TO WS-CWD
           END-READ
           CLOSE PATH-FILE

           COMPUTE WS-CWD-LEN = FUNCTION LENGTH(
               FUNCTION TRIM(WS-CWD TRAILING))

      *> Extract directory basename (dir_name)
           MOVE SPACES TO WS-DIR-NAME
           MOVE 0 TO WS-SLASH-POS
           PERFORM VARYING WS-I FROM WS-CWD-LEN BY -1
               UNTIL WS-I = 0 OR WS-SLASH-POS > 0
               IF WS-CWD(WS-I:1) = "/"
                   MOVE WS-I TO WS-SLASH-POS
               END-IF
           END-PERFORM
           IF WS-SLASH-POS > 0 AND WS-SLASH-POS < WS-CWD-LEN
               COMPUTE WS-TRIM-IDX = WS-SLASH-POS + 1
               COMPUTE WS-DIR-NAME-LEN = WS-CWD-LEN - WS-SLASH-POS
               MOVE WS-CWD(WS-TRIM-IDX:WS-DIR-NAME-LEN) TO WS-DIR-NAME
           ELSE
               MOVE WS-CWD TO WS-DIR-NAME
               MOVE WS-CWD-LEN TO WS-DIR-NAME-LEN
           END-IF

           MOVE SPACES TO WS-VIEWER-PATH
           IF WS-CWD = "/"
               STRING "/" C-VIEWER-NAME DELIMITED BY SIZE
                   INTO WS-VIEWER-PATH
           ELSE
               STRING WS-CWD(1:WS-CWD-LEN) "/" C-VIEWER-NAME
                   DELIMITED BY SIZE
                   INTO WS-VIEWER-PATH
           END-IF.

       COLLECT-IMAGES.
           MOVE 0 TO WS-IMG-COUNT
           MOVE WS-CWD TO WS-ESC-SHELL-IN
           PERFORM SHELL-ESCAPE
           MOVE SPACES TO WS-CMD
           STRING "cd " DELIMITED BY SIZE
               FUNCTION TRIM(WS-ESC-SHELL-OUT TRAILING)
               DELIMITED BY SIZE
               " && for f in * .*; do " DELIMITED BY SIZE
               "if [ -f ""$f"" ]; then " DELIMITED BY SIZE
               "sz=$(wc -c < ""$f"" | tr -d ' '); "
               DELIMITED BY SIZE
               "printf '%s\t%s\n' ""$sz"" ""$f""; "
               DELIMITED BY SIZE
               "fi; done > " DELIMITED BY SIZE
               FUNCTION TRIM(WS-TMP-LIST-PATH TRAILING)
               DELIMITED BY SIZE
               INTO WS-CMD
           CALL "SYSTEM" USING WS-CMD RETURNING WS-CMD-RC
           IF WS-CMD-RC NOT = 0
               DISPLAY "Error scanning directory." UPON SYSERR
               PERFORM CLEANUP-TEMP-FILES
               MOVE 1 TO RETURN-CODE
               STOP RUN
           END-IF

           OPEN INPUT ENTRY-FILE
           IF WS-FILE-STATUS NOT = "00"
               DISPLAY "Error opening directory listing." UPON SYSERR
               PERFORM CLEANUP-TEMP-FILES
               MOVE 1 TO RETURN-CODE
               STOP RUN
           END-IF

           SET NOT-EOF TO TRUE
           PERFORM UNTIL END-OF-FILE
               MOVE SPACES TO ENTRY-REC
               READ ENTRY-FILE
                   AT END
                       SET END-OF-FILE TO TRUE
                   NOT AT END
                       PERFORM PROCESS-ENTRY-LINE
               END-READ
           END-PERFORM
           CLOSE ENTRY-FILE.

       PROCESS-ENTRY-LINE.
           MOVE 0 TO WS-TAB-POS
           COMPUTE WS-LINE-LEN = FUNCTION LENGTH(
               FUNCTION TRIM(ENTRY-REC TRAILING))
           PERFORM VARYING WS-I FROM 1 BY 1
               UNTIL WS-I > WS-LINE-LEN OR WS-TAB-POS > 0
               IF ENTRY-REC(WS-I:1) = X"09"
                   MOVE WS-I TO WS-TAB-POS
               END-IF
           END-PERFORM
           IF WS-TAB-POS <= 1 OR WS-TAB-POS >= WS-LINE-LEN
               EXIT PARAGRAPH
           END-IF

           MOVE SPACES TO WS-PARSED-SIZE-STR WS-PARSED-NAME
           COMPUTE WS-TRIM-IDX = WS-TAB-POS - 1
           MOVE ENTRY-REC(1:WS-TRIM-IDX) TO WS-PARSED-SIZE-STR
           COMPUTE WS-TRIM-IDX = WS-TAB-POS + 1
           COMPUTE WS-J = WS-LINE-LEN - WS-TAB-POS
           MOVE ENTRY-REC(WS-TRIM-IDX:WS-J) TO WS-PARSED-NAME

           PERFORM CHECK-IS-IMAGE
           IF IS-IMAGE AND WS-IMG-COUNT < C-MAX-IMAGES
               ADD 1 TO WS-IMG-COUNT
               MOVE WS-PARSED-NAME TO WS-IMG-REL(WS-IMG-COUNT)
               MOVE WS-J TO WS-IMG-REL-LEN(WS-IMG-COUNT)
               MOVE FUNCTION NUMVAL(WS-PARSED-SIZE-STR)
                   TO WS-SIZE-BYTES
               MOVE WS-SIZE-BYTES TO WS-IMG-SIZE(WS-IMG-COUNT)
               PERFORM FORMAT-FILE-SIZE
               MOVE WS-TMP-SIZE-STR TO WS-IMG-SIZE-STR(WS-IMG-COUNT)
           END-IF.

       CHECK-IS-IMAGE.
           SET NOT-IMAGE TO TRUE
           MOVE 0 TO WS-DOT-POS
           PERFORM VARYING WS-I FROM WS-J BY -1
               UNTIL WS-I = 0 OR WS-DOT-POS > 0
               IF WS-PARSED-NAME(WS-I:1) = "."
                   MOVE WS-I TO WS-DOT-POS
               END-IF
           END-PERFORM
           IF WS-DOT-POS = 0 OR WS-DOT-POS >= WS-J
               EXIT PARAGRAPH
           END-IF

           COMPUTE WS-TRIM-IDX = WS-DOT-POS + 1
           COMPUTE WS-EXT-LEN = WS-J - WS-DOT-POS
           MOVE SPACES TO WS-EXT
           MOVE FUNCTION LOWER-CASE(
               WS-PARSED-NAME(WS-TRIM-IDX:WS-EXT-LEN)) TO WS-EXT

           EVALUATE FUNCTION TRIM(WS-EXT TRAILING)
               WHEN "png"
               WHEN "jpg"
               WHEN "jpeg"
               WHEN "webp"
               WHEN "gif"
               WHEN "svg"
               WHEN "bmp"
               WHEN "tiff"
               WHEN "ico"
                   SET IS-IMAGE TO TRUE
               WHEN OTHER
                   SET NOT-IMAGE TO TRUE
           END-EVALUATE.

       FORMAT-FILE-SIZE.
           MOVE SPACES TO WS-TMP-SIZE-STR
           IF WS-SIZE-BYTES < 1024
               MOVE WS-SIZE-BYTES TO WS-SIZE-DISP-INT
               STRING FUNCTION TRIM(WS-SIZE-DISP-INT LEADING)
                   " B" DELIMITED BY SIZE
                   INTO WS-TMP-SIZE-STR
           ELSE IF WS-SIZE-BYTES < 1048576
               COMPUTE WS-SIZE-FLOAT = WS-SIZE-BYTES / 1024.0
               MOVE WS-SIZE-FLOAT TO WS-SIZE-DISP-DEC
               STRING FUNCTION TRIM(WS-SIZE-DISP-DEC LEADING)
                   " KB" DELIMITED BY SIZE
                   INTO WS-TMP-SIZE-STR
           ELSE
               COMPUTE WS-SIZE-FLOAT = WS-SIZE-BYTES / 1048576.0
               MOVE WS-SIZE-FLOAT TO WS-SIZE-DISP-DEC
               STRING FUNCTION TRIM(WS-SIZE-DISP-DEC LEADING)
                   " MB" DELIMITED BY SIZE
                   INTO WS-TMP-SIZE-STR
           END-IF.

      *>****************************************************************
      *> Pure COBOL Shell Sort with Natural Case-Insensitive Comparison
      *> Ensures img2.png comes before img10.png, just like Rust natord!
      *>****************************************************************
       SORT-IMAGES-NATURAL.
           IF WS-IMG-COUNT <= 1
               EXIT PARAGRAPH
           END-IF
           COMPUTE WS-GAP = WS-IMG-COUNT / 2
           PERFORM UNTIL WS-GAP = 0
               PERFORM VARYING WS-I FROM WS-GAP BY 1
                   UNTIL WS-I >= WS-IMG-COUNT
                   COMPUTE WS-J = WS-I + 1
                   MOVE WS-IMG-ENTRY(WS-J) TO WS-TEMP-ENTRY
                   MOVE WS-TMP-REL TO WS-CMP-B
                   MOVE WS-TMP-REL-LEN TO WS-CMP-B-LEN
                   MOVE "Y" TO WS-SWAP-FLAG
                   PERFORM UNTIL WS-J <= WS-GAP OR WS-SWAP-FLAG = "N"
                       COMPUTE WS-K = WS-J - WS-GAP
                       MOVE WS-IMG-REL(WS-K) TO WS-CMP-A
                       MOVE WS-IMG-REL-LEN(WS-K) TO WS-CMP-A-LEN
                       PERFORM COMPARE-NATURAL-IC
                       IF WS-CMP-RESULT > 0
                           MOVE WS-IMG-ENTRY(WS-K)
                               TO WS-IMG-ENTRY(WS-J)
                           MOVE WS-K TO WS-J
                       ELSE
                           MOVE "N" TO WS-SWAP-FLAG
                       END-IF
                   END-PERFORM
                   MOVE WS-TEMP-ENTRY TO WS-IMG-ENTRY(WS-J)
               END-PERFORM
               COMPUTE WS-GAP = WS-GAP / 2
           END-PERFORM.

       COMPARE-NATURAL-IC.
           MOVE 1 TO WS-PA
           MOVE 1 TO WS-PB
           MOVE 0 TO WS-CMP-RESULT
           PERFORM UNTIL WS-CMP-RESULT NOT = 0
               OR (WS-PA > WS-CMP-A-LEN AND WS-PB > WS-CMP-B-LEN)
               IF WS-PA > WS-CMP-A-LEN
                   MOVE -1 TO WS-CMP-RESULT
                   EXIT PERFORM
               END-IF
               IF WS-PB > WS-CMP-B-LEN
                   MOVE 1 TO WS-CMP-RESULT
                   EXIT PERFORM
               END-IF

               MOVE WS-CMP-A(WS-PA:1) TO WS-CA
               MOVE WS-CMP-B(WS-PB:1) TO WS-CB

               IF (WS-CA >= "0" AND WS-CA <= "9")
                   AND (WS-CB >= "0" AND WS-CB <= "9")
      *> Skip leading zeros in both numeric runs
                   MOVE WS-PA TO WS-ZA
                   PERFORM UNTIL WS-PA > WS-CMP-A-LEN
                       OR WS-CMP-A(WS-PA:1) NOT = "0"
                       ADD 1 TO WS-PA
                   END-PERFORM
                   MOVE WS-PB TO WS-ZB
                   PERFORM UNTIL WS-PB > WS-CMP-B-LEN
                       OR WS-CMP-B(WS-PB:1) NOT = "0"
                       ADD 1 TO WS-PB
                   END-PERFORM
      *> Find end of significant digits in A
                   MOVE WS-PA TO WS-SA
                   PERFORM UNTIL WS-PA > WS-CMP-A-LEN
                       OR WS-CMP-A(WS-PA:1) < "0"
                       OR WS-CMP-A(WS-PA:1) > "9"
                       ADD 1 TO WS-PA
                   END-PERFORM
                   COMPUTE WS-LA = WS-PA - WS-SA
      *> Find end of significant digits in B
                   MOVE WS-PB TO WS-SB
                   PERFORM UNTIL WS-PB > WS-CMP-B-LEN
                       OR WS-CMP-B(WS-PB:1) < "0"
                       OR WS-CMP-B(WS-PB:1) > "9"
                       ADD 1 TO WS-PB
                   END-PERFORM
                   COMPUTE WS-LB = WS-PB - WS-SB

                   IF WS-LA < WS-LB
                       MOVE -1 TO WS-CMP-RESULT
                   ELSE IF WS-LA > WS-LB
                       MOVE 1 TO WS-CMP-RESULT
                   ELSE
                       MOVE 0 TO WS-DIGIT-CMP
                       PERFORM VARYING WS-DC FROM 0 BY 1
                           UNTIL WS-DC >= WS-LA OR WS-DIGIT-CMP NOT = 0
                           IF WS-CMP-A(WS-SA + WS-DC:1)
                               < WS-CMP-B(WS-SB + WS-DC:1)
                               MOVE -1 TO WS-DIGIT-CMP
                           ELSE IF WS-CMP-A(WS-SA + WS-DC:1)
                               > WS-CMP-B(WS-SB + WS-DC:1)
                               MOVE 1 TO WS-DIGIT-CMP
                           END-IF
                       END-PERFORM
                       IF WS-DIGIT-CMP NOT = 0
                           MOVE WS-DIGIT-CMP TO WS-CMP-RESULT
                       ELSE
      *> Same numeric value; fewer leading zeros sorts first
                           COMPUTE WS-NA = WS-SA - WS-ZA
                           COMPUTE WS-NB = WS-SB - WS-ZB
                           IF WS-NA < WS-NB
                               MOVE -1 TO WS-CMP-RESULT
                           ELSE IF WS-NA > WS-NB
                               MOVE 1 TO WS-CMP-RESULT
                           END-IF
                       END-IF
                   END-IF
               ELSE
                   MOVE FUNCTION LOWER-CASE(WS-CA) TO WS-CA-LOW
                   MOVE FUNCTION LOWER-CASE(WS-CB) TO WS-CB-LOW
                   IF WS-CA-LOW < WS-CB-LOW
                       MOVE -1 TO WS-CMP-RESULT
                   ELSE IF WS-CA-LOW > WS-CB-LOW
                       MOVE 1 TO WS-CMP-RESULT
                   ELSE
                       ADD 1 TO WS-PA
                       ADD 1 TO WS-PB
                   END-IF
               END-IF
           END-PERFORM.

       RENDER-HTML.
           MOVE WS-DIR-NAME TO WS-ESC-IN
           MOVE WS-DIR-NAME-LEN TO WS-ESC-IN-LEN
           PERFORM ESCAPE-HTML
           MOVE WS-ESC-OUT TO WS-DIR-NAME-HTML

           MOVE WS-CWD TO WS-ESC-IN
           MOVE WS-CWD-LEN TO WS-ESC-IN-LEN
           PERFORM ESCAPE-HTML
           MOVE WS-ESC-OUT TO WS-DIR-PATH-HTML

           MOVE WS-IMG-COUNT TO WS-COUNT-STR

           OPEN OUTPUT HTML-FILE
           IF WS-OUT-STATUS NOT = "00"
               DISPLAY "Error creating viewer file." UPON SYSERR
               PERFORM CLEANUP-TEMP-FILES
               MOVE 1 TO RETURN-CODE
               STOP RUN
           END-IF

           MOVE "<!DOCTYPE html>" TO HTML-REC
           WRITE HTML-REC
           MOVE "<html lang=""en"">" TO HTML-REC
           WRITE HTML-REC
           MOVE "<head>" TO HTML-REC
           WRITE HTML-REC
           MOVE "  <meta charset=""UTF-8"">" TO HTML-REC
           WRITE HTML-REC
           MOVE "  <meta name=""viewport"" content=""width=device-width, initial-scale=1.0"">"
               TO HTML-REC
           WRITE HTML-REC
           MOVE SPACES TO HTML-REC
           STRING "  <title>Image Scroller - "
               FUNCTION TRIM(WS-DIR-NAME-HTML TRAILING)
               "</title>" DELIMITED BY SIZE
               INTO HTML-REC
           WRITE HTML-REC
           MOVE "  <link rel=""preconnect"" href=""https://fonts.googleapis.com"">"
               TO HTML-REC
           WRITE HTML-REC
           MOVE "  <link rel=""preconnect"" href=""https://fonts.gstatic.com"" crossorigin>"
               TO HTML-REC
           WRITE HTML-REC
           MOVE "  <link href=""https://fonts.googleapis.com/css2?family=Inter:wght@400;500;600&family=JetBrains+Mono:wght@400;500;600&display=swap"" rel=""stylesheet"">"
               TO HTML-REC
           WRITE HTML-REC

           MOVE "  <style>" TO HTML-REC
           WRITE HTML-REC
           MOVE "web/scroller.css" TO WS-ASSET-NAME
           PERFORM STREAM-WEB-ASSET
           MOVE "  </style>" TO HTML-REC
           WRITE HTML-REC
           MOVE "</head>" TO HTML-REC
           WRITE HTML-REC
           MOVE "<body>" TO HTML-REC
           WRITE HTML-REC
           MOVE "  <div id=""progress-bar""></div>" TO HTML-REC
           WRITE HTML-REC

           MOVE "  <header>" TO HTML-REC
           WRITE HTML-REC
           MOVE "    <div class=""header-left"">" TO HTML-REC
           WRITE HTML-REC
           MOVE SPACES TO HTML-REC
           STRING "      <div class=""dir-name"" title="""
               FUNCTION TRIM(WS-DIR-PATH-HTML TRAILING)
               """>"
               FUNCTION TRIM(WS-DIR-PATH-HTML TRAILING)
               "</div>" DELIMITED BY SIZE
               INTO HTML-REC
           WRITE HTML-REC
           MOVE "      <div class=""image-counter"">" TO HTML-REC
           WRITE HTML-REC
           MOVE "        <input" TO HTML-REC
           WRITE HTML-REC
           MOVE "          type=""number""" TO HTML-REC
           WRITE HTML-REC
           MOVE "          id=""current-index""" TO HTML-REC
           WRITE HTML-REC
           MOVE "          min=""1""" TO HTML-REC
           WRITE HTML-REC
           MOVE SPACES TO HTML-REC
           STRING "          max="""
               FUNCTION TRIM(WS-COUNT-STR LEADING)
               """" DELIMITED BY SIZE
               INTO HTML-REC
           WRITE HTML-REC
           MOVE "          value=""1""" TO HTML-REC
           WRITE HTML-REC
           MOVE "          aria-label=""Go to page number""" TO HTML-REC
           WRITE HTML-REC
           MOVE "          title=""Type page number and press Enter"""
               TO HTML-REC
           WRITE HTML-REC
           MOVE "        />" TO HTML-REC
           WRITE HTML-REC
           MOVE SPACES TO HTML-REC
           STRING "        <span class=""total"">/ "
               FUNCTION TRIM(WS-COUNT-STR LEADING)
               "</span>" DELIMITED BY SIZE
               INTO HTML-REC
           WRITE HTML-REC
           MOVE "      </div>" TO HTML-REC
           WRITE HTML-REC
           MOVE "    </div>" TO HTML-REC
           WRITE HTML-REC

           MOVE "    <div class=""active-filename"" id=""active-filename"">Loading...</div>"
               TO HTML-REC
           WRITE HTML-REC
           MOVE "    <div class=""controls"">" TO HTML-REC
           WRITE HTML-REC
           MOVE "      <div class=""control-group""><span>Width</span><input type=""range"" id=""width-slider"" min=""30"" max=""100"" value=""100""></div>"
               TO HTML-REC
           WRITE HTML-REC
           MOVE "      <div class=""control-group""><span>Gap</span><input type=""range"" id=""gap-slider"" min=""0"" max=""150"" value=""40""></div>"
               TO HTML-REC
           WRITE HTML-REC
           MOVE "      <div class=""control-group check""><label><input type=""checkbox"" id=""sticky-checkbox""><span>Sticky</span></label></div>"
               TO HTML-REC
           WRITE HTML-REC
           MOVE "      <button class=""btn btn-icon"" id=""snap-toggle"" title=""Toggle Snap Scrolling (N)"">Snap</button>"
               TO HTML-REC
           WRITE HTML-REC
           MOVE "      <button class=""btn btn-icon"" id=""theme-btn"" title=""Toggle Dark/Light Mode (T)"">◑</button>"
               TO HTML-REC
           WRITE HTML-REC
           MOVE "      <div class=""nav-buttons""><button class=""btn"" id=""prev-btn"" title=""Previous (Up/Left)"">Prev</button><button class=""btn"" id=""next-btn"" title=""Next (Down/Right/Space)"">Next</button></div>"
               TO HTML-REC
           WRITE HTML-REC
           MOVE "      <button class=""btn btn-icon"" id=""help-btn"" title=""Keyboard Shortcuts (?)"">?</button>"
               TO HTML-REC
           WRITE HTML-REC
           MOVE "    </div>" TO HTML-REC
           WRITE HTML-REC
           MOVE "  </header>" TO HTML-REC
           WRITE HTML-REC

           MOVE "  <main class=""image-feed"" id=""image-feed"">"
               TO HTML-REC
           WRITE HTML-REC

           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > WS-IMG-COUNT
               COMPUTE WS-IDX0 = WS-I - 1
               MOVE WS-IDX0 TO WS-IDX0-STR
               MOVE WS-I TO WS-IDX1-STR

               MOVE WS-IMG-REL(WS-I) TO WS-ESC-IN
               MOVE WS-IMG-REL-LEN(WS-I) TO WS-ESC-IN-LEN
               PERFORM ESCAPE-HTML
               MOVE WS-ESC-OUT TO WS-REL-HTML

               MOVE SPACES TO WS-ABS-PATH
               IF WS-CWD = "/"
                   STRING "/" WS-IMG-REL(WS-I)(1:WS-IMG-REL-LEN(WS-I))
                       DELIMITED BY SIZE INTO WS-ABS-PATH
               ELSE
                   STRING WS-CWD(1:WS-CWD-LEN) "/"
                       WS-IMG-REL(WS-I)(1:WS-IMG-REL-LEN(WS-I))
                       DELIMITED BY SIZE INTO WS-ABS-PATH
               END-IF
               MOVE WS-ABS-PATH TO WS-ESC-IN
               COMPUTE WS-ESC-IN-LEN = FUNCTION LENGTH(
                   FUNCTION TRIM(WS-ABS-PATH TRAILING))
               PERFORM ESCAPE-HTML
               MOVE WS-ESC-OUT TO WS-ABS-HTML

               MOVE SPACES TO HTML-REC
               STRING "    <div class=""image-card"" id=""card-"
                   FUNCTION TRIM(WS-IDX0-STR LEADING)
                   """ data-index="""
                   FUNCTION TRIM(WS-IDX0-STR LEADING)
                   """>" DELIMITED BY SIZE
                   INTO HTML-REC
               WRITE HTML-REC

               MOVE "      <div class=""image-header"">" TO HTML-REC
               WRITE HTML-REC
               MOVE SPACES TO HTML-REC
               STRING "        <div class=""image-info-left"">"
                   "<span class=""image-index"">"
                   FUNCTION TRIM(WS-IDX1-STR LEADING)
                   "</span><span class=""image-name"">"
                   FUNCTION TRIM(WS-REL-HTML TRAILING)
                   "</span></div>" DELIMITED BY SIZE
                   INTO HTML-REC
               WRITE HTML-REC

               MOVE SPACES TO HTML-REC
               STRING "        <div class=""image-info-right"">"
                   "<span class=""image-meta"">"
                   FUNCTION TRIM(WS-IMG-SIZE-STR(WS-I) TRAILING)
                   "</span><span class=""image-meta"" id=""meta-size-"
                   FUNCTION TRIM(WS-IDX0-STR LEADING)
                   """>Loading...</span></div>" DELIMITED BY SIZE
                   INTO HTML-REC
               WRITE HTML-REC
               MOVE "      </div>" TO HTML-REC
               WRITE HTML-REC

               MOVE SPACES TO HTML-REC
               STRING "      <div class=""image-wrapper"">"
                   "<img src="""
                   FUNCTION TRIM(WS-REL-HTML TRAILING)
                   """ onload=""updateImageInfo(this, "
                   FUNCTION TRIM(WS-IDX0-STR LEADING)
                   ")"" loading=""lazy"" alt="""
                   FUNCTION TRIM(WS-REL-HTML TRAILING)
                   """></div>" DELIMITED BY SIZE
                   INTO HTML-REC
               WRITE HTML-REC

               MOVE "      <div class=""image-actions"">" TO HTML-REC
               WRITE HTML-REC
               MOVE SPACES TO HTML-REC
               STRING "        <button class=""btn btn-action"" "
                   "id=""copy-rel-btn-"
                   FUNCTION TRIM(WS-IDX0-STR LEADING)
                   """ data-relative="""
                   FUNCTION TRIM(WS-REL-HTML TRAILING)
                   """ onclick=""copyRelPath("
                   FUNCTION TRIM(WS-IDX0-STR LEADING)
                   ")"" title=""Copy relative filename"">"
                   "Copy Name</button>" DELIMITED BY SIZE
                   INTO HTML-REC
               WRITE HTML-REC
               MOVE SPACES TO HTML-REC
               STRING "        <button class=""btn btn-action"" "
                   "id=""copy-abs-btn-"
                   FUNCTION TRIM(WS-IDX0-STR LEADING)
                   """ data-absolute="""
                   FUNCTION TRIM(WS-ABS-HTML TRAILING)
                   """ onclick=""copyAbsPath("
                   FUNCTION TRIM(WS-IDX0-STR LEADING)
                   ")"" title=""Copy absolute path"">"
                   "Copy Path</button>" DELIMITED BY SIZE
                   INTO HTML-REC
               WRITE HTML-REC
               MOVE SPACES TO HTML-REC
               STRING "        <a href="""
                   FUNCTION TRIM(WS-REL-HTML TRAILING)
                   """ target=""_blank"" class=""btn btn-action"">"
                   "Open Original</a>" DELIMITED BY SIZE
                   INTO HTML-REC
               WRITE HTML-REC
               MOVE "      </div>" TO HTML-REC
               WRITE HTML-REC
               MOVE "    </div>" TO HTML-REC
               WRITE HTML-REC
           END-PERFORM

           MOVE "  </main>" TO HTML-REC
           WRITE HTML-REC

           MOVE "  <div class=""help-modal"" id=""help-modal"">"
               TO HTML-REC
           WRITE HTML-REC
           MOVE "    <div class=""help-title""><span>Shortcuts</span><span class=""help-close"" id=""help-close"">×</span></div>"
               TO HTML-REC
           WRITE HTML-REC
           MOVE "    <div class=""shortcut-list"">" TO HTML-REC
           WRITE HTML-REC
           MOVE "      <div class=""shortcut-item""><span>Next Image</span><span class=""key"">Space</span> / <span class=""key"">↓</span> / <span class=""key"">J</span></div>"
               TO HTML-REC
           WRITE HTML-REC
           MOVE "      <div class=""shortcut-item""><span>Prev Image</span><span class=""key"">↑</span> / <span class=""key"">K</span></div>"
               TO HTML-REC
           WRITE HTML-REC
           MOVE "      <div class=""shortcut-item""><span>Scroll slightly</span><span class=""key"">W</span> (up) / <span class=""key"">S</span> (down)</div>"
               TO HTML-REC
           WRITE HTML-REC
           MOVE "      <div class=""shortcut-item""><span>Adjust Width</span><span><span class=""key"">H</span>/<span class=""key"">L</span>/<span class=""key"">A</span>/<span class=""key"">D</span>/<span class=""key"">←</span>/<span class=""key"">→</span></span></div>"
               TO HTML-REC
           WRITE HTML-REC
           MOVE "      <div class=""shortcut-item""><span>First / Last</span><span class=""key"">Home</span> / <span class=""key"">End</span></div>"
               TO HTML-REC
           WRITE HTML-REC
           MOVE "      <div class=""shortcut-item""><span>Image Fullscreen</span><span class=""key"">F</span></div>"
               TO HTML-REC
           WRITE HTML-REC
           MOVE "      <div class=""shortcut-item""><span>Toggle Snap</span><span class=""key"">N</span></div>"
               TO HTML-REC
           WRITE HTML-REC
           MOVE "      <div class=""shortcut-item""><span>Toggle Theme</span><span class=""key"">T</span></div>"
               TO HTML-REC
           WRITE HTML-REC
           MOVE "      <div class=""shortcut-item""><span>Reset Width</span><span class=""key"">0</span></div>"
               TO HTML-REC
           WRITE HTML-REC
           MOVE "      <div class=""shortcut-item""><span>Show Help</span><span class=""key"">?</span></div>"
               TO HTML-REC
           WRITE HTML-REC
           MOVE "    </div>" TO HTML-REC
           WRITE HTML-REC
           MOVE "  </div>" TO HTML-REC
           WRITE HTML-REC

      *> Emit images JSON array
           MOVE "  <script>const images = [" TO HTML-REC
           WRITE HTML-REC
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > WS-IMG-COUNT
               MOVE WS-IMG-REL(WS-I) TO WS-ESC-IN
               MOVE WS-IMG-REL-LEN(WS-I) TO WS-ESC-IN-LEN
               PERFORM ESCAPE-JSON
               MOVE WS-ESC-OUT TO WS-REL-JSON
               MOVE SPACES TO HTML-REC
               IF WS-I < WS-IMG-COUNT
                   STRING "    """
                       FUNCTION TRIM(WS-REL-JSON TRAILING)
                       """," DELIMITED BY SIZE
                       INTO HTML-REC
               ELSE
                   STRING "    """
                       FUNCTION TRIM(WS-REL-JSON TRAILING)
                       """" DELIMITED BY SIZE
                       INTO HTML-REC
               END-IF
               WRITE HTML-REC
           END-PERFORM
           MOVE "  ];</script>" TO HTML-REC
           WRITE HTML-REC

           MOVE "  <script>" TO HTML-REC
           WRITE HTML-REC
           MOVE "web/scroller.js" TO WS-ASSET-NAME
           PERFORM STREAM-WEB-ASSET
           MOVE "  </script>" TO HTML-REC
           WRITE HTML-REC
           MOVE "</body>" TO HTML-REC
           WRITE HTML-REC
           MOVE "</html>" TO HTML-REC
           WRITE HTML-REC

           CLOSE HTML-FILE.

       STREAM-WEB-ASSET.
           MOVE SPACES TO WS-ASSET-PATH
           STRING FUNCTION TRIM(WS-EXE-DIR TRAILING)
               "/" FUNCTION TRIM(WS-ASSET-NAME TRAILING)
               DELIMITED BY SIZE
               INTO WS-ASSET-PATH
           OPEN INPUT ASSET-FILE
           IF WS-ASSET-STATUS NOT = "00"
               MOVE SPACES TO WS-ASSET-PATH
               STRING FUNCTION TRIM(WS-EXE-DIR TRAILING)
                   "/../" FUNCTION TRIM(WS-ASSET-NAME TRAILING)
                   DELIMITED BY SIZE
                   INTO WS-ASSET-PATH
               OPEN INPUT ASSET-FILE
           END-IF
           IF WS-ASSET-STATUS NOT = "00"
               MOVE WS-ASSET-NAME TO WS-ASSET-PATH
               OPEN INPUT ASSET-FILE
           END-IF
           IF WS-ASSET-STATUS NOT = "00"
               DISPLAY "Error opening asset: "
                   FUNCTION TRIM(WS-ASSET-NAME TRAILING)
                   UPON SYSERR
               EXIT PARAGRAPH
           END-IF
           SET NOT-EOF TO TRUE
           PERFORM UNTIL END-OF-FILE
               MOVE SPACES TO ASSET-REC
               READ ASSET-FILE
                   AT END
                       SET END-OF-FILE TO TRUE
                   NOT AT END
                       MOVE ASSET-REC TO HTML-REC
                       WRITE HTML-REC
               END-READ
           END-PERFORM
           CLOSE ASSET-FILE.

       ESCAPE-HTML.
           MOVE SPACES TO WS-ESC-OUT
           MOVE 1 TO WS-ESC-OUT-LEN
           PERFORM VARYING WS-ESC-IDX FROM 1 BY 1
               UNTIL WS-ESC-IDX > WS-ESC-IN-LEN
               MOVE WS-ESC-IN(WS-ESC-IDX:1) TO WS-ESC-CH
               EVALUATE WS-ESC-CH
                   WHEN "&"
                       STRING "&amp;" DELIMITED BY SIZE
                           INTO WS-ESC-OUT WITH POINTER WS-ESC-OUT-LEN
                   WHEN "<"
                       STRING "&lt;" DELIMITED BY SIZE
                           INTO WS-ESC-OUT WITH POINTER WS-ESC-OUT-LEN
                   WHEN ">"
                       STRING "&gt;" DELIMITED BY SIZE
                           INTO WS-ESC-OUT WITH POINTER WS-ESC-OUT-LEN
                   WHEN """"
                       STRING "&quot;" DELIMITED BY SIZE
                           INTO WS-ESC-OUT WITH POINTER WS-ESC-OUT-LEN
                   WHEN "'"
                       STRING "&#x27;" DELIMITED BY SIZE
                           INTO WS-ESC-OUT WITH POINTER WS-ESC-OUT-LEN
                   WHEN OTHER
                       STRING WS-ESC-CH DELIMITED BY SIZE
                           INTO WS-ESC-OUT WITH POINTER WS-ESC-OUT-LEN
               END-EVALUATE
           END-PERFORM.

       ESCAPE-JSON.
           MOVE SPACES TO WS-ESC-OUT
           MOVE 1 TO WS-ESC-OUT-LEN
           PERFORM VARYING WS-ESC-IDX FROM 1 BY 1
               UNTIL WS-ESC-IDX > WS-ESC-IN-LEN
               MOVE WS-ESC-IN(WS-ESC-IDX:1) TO WS-ESC-CH
               EVALUATE WS-ESC-CH
                   WHEN "\"
                       STRING "\\" DELIMITED BY SIZE
                           INTO WS-ESC-OUT WITH POINTER WS-ESC-OUT-LEN
                   WHEN """"
                       STRING "\""" DELIMITED BY SIZE
                           INTO WS-ESC-OUT WITH POINTER WS-ESC-OUT-LEN
                   WHEN OTHER
                       STRING WS-ESC-CH DELIMITED BY SIZE
                           INTO WS-ESC-OUT WITH POINTER WS-ESC-OUT-LEN
               END-EVALUATE
           END-PERFORM.

       SHELL-ESCAPE.
           MOVE SPACES TO WS-ESC-SHELL-OUT
           MOVE 1 TO WS-ESC-OUT-LEN
           STRING "'" DELIMITED BY SIZE
               INTO WS-ESC-SHELL-OUT WITH POINTER WS-ESC-OUT-LEN
           COMPUTE WS-ESC-IN-LEN = FUNCTION LENGTH(
               FUNCTION TRIM(WS-ESC-SHELL-IN TRAILING))
           PERFORM VARYING WS-ESC-IDX FROM 1 BY 1
               UNTIL WS-ESC-IDX > WS-ESC-IN-LEN
               MOVE WS-ESC-SHELL-IN(WS-ESC-IDX:1) TO WS-ESC-CH
               IF WS-ESC-CH = "'"
                   STRING "'\''" DELIMITED BY SIZE
                       INTO WS-ESC-SHELL-OUT
                       WITH POINTER WS-ESC-OUT-LEN
               ELSE
                   STRING WS-ESC-CH DELIMITED BY SIZE
                       INTO WS-ESC-SHELL-OUT
                       WITH POINTER WS-ESC-OUT-LEN
               END-IF
           END-PERFORM
           STRING "'" DELIMITED BY SIZE
               INTO WS-ESC-SHELL-OUT WITH POINTER WS-ESC-OUT-LEN.

       OPEN-IN-BROWSER.
           MOVE SPACES TO WS-CMD
           STRING "uname -s > " DELIMITED BY SIZE
               FUNCTION TRIM(WS-TMP-UNAME-PATH TRAILING)
               DELIMITED BY SIZE
               INTO WS-CMD
           CALL "SYSTEM" USING WS-CMD

           MOVE SPACES TO WS-UNAME
           MOVE WS-TMP-UNAME-PATH TO WS-ASSET-PATH
           OPEN INPUT ASSET-FILE
           IF WS-ASSET-STATUS = "00"
               READ ASSET-FILE INTO WS-UNAME
                   AT END MOVE SPACES TO WS-UNAME
               END-READ
               CLOSE ASSET-FILE
           END-IF
           CALL "CBL_DELETE_FILE" USING WS-TMP-UNAME-PATH
               RETURNING WS-CLEANUP-RC

           MOVE WS-VIEWER-PATH TO WS-ESC-SHELL-IN
           PERFORM SHELL-ESCAPE
           MOVE SPACES TO WS-CMD
           IF FUNCTION TRIM(WS-UNAME TRAILING) = "Darwin"
               STRING "open " DELIMITED BY SIZE
                   FUNCTION TRIM(WS-ESC-SHELL-OUT TRAILING)
                   " </dev/null >/dev/null 2>&1 &" DELIMITED BY SIZE
                   INTO WS-CMD
           ELSE
               STRING "xdg-open " DELIMITED BY SIZE
                   FUNCTION TRIM(WS-ESC-SHELL-OUT TRAILING)
                   " </dev/null >/dev/null 2>&1 &" DELIMITED BY SIZE
                   INTO WS-CMD
           END-IF
           CALL "SYSTEM" USING WS-CMD.

       SPAWN-CLEANUP-PROCESS.
           MOVE WS-EXE-PATH TO WS-ESC-SHELL-IN
           PERFORM SHELL-ESCAPE
           MOVE SPACES TO WS-CMD
           STRING "nohup " DELIMITED BY SIZE
               FUNCTION TRIM(WS-ESC-SHELL-OUT TRAILING)
               " --cleanup-after" DELIMITED BY SIZE
               INTO WS-CMD
           MOVE WS-VIEWER-PATH TO WS-ESC-SHELL-IN
           PERFORM SHELL-ESCAPE
           MOVE SPACES TO WS-CMD2
           STRING FUNCTION TRIM(WS-CMD TRAILING)
               " " FUNCTION TRIM(WS-ESC-SHELL-OUT TRAILING)
               " </dev/null >/dev/null 2>&1 &" DELIMITED BY SIZE
               INTO WS-CMD2
           CALL "SYSTEM" USING WS-CMD2.

       CLEANUP-TEMP-FILES.
           CALL "CBL_DELETE_FILE" USING WS-TMP-DIR-PATH
               RETURNING WS-CLEANUP-RC
           CALL "CBL_DELETE_FILE" USING WS-TMP-LIST-PATH
               RETURNING WS-CLEANUP-RC
           CALL "CBL_DELETE_FILE" USING WS-TMP-UNAME-PATH
               RETURNING WS-CLEANUP-RC.

       END PROGRAM SCROLLER.
