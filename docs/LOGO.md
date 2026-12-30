# The logo

Picked by Chris Dec 29, 2026 (number 5 in docs/mockups/start-logo-f5.png).
8 columns by 5 rows, plain PETSCII (the C64's own characters, either set):
the S white (1), the T light red (10), the U yellow (7), on black.

Screen codes:

    e9 e0 e0 e0 e0 e0 20 e0
    e0 20 20 e1 61 e0 20 e0
    5f e0 df e1 61 e0 20 e0
    20 20 e0 e1 61 e0 20 e0
    e0 e0 69 e1 61 5f e0 69

Colors:

    1  1  10 10 10 10 -  7
    1  -  -  10 10 7  -  7
    1  1  1  10 10 7  -  7
    -  -  1  10 10 7  -  7
    1  1  1  10 10 7  7  7

On the start-up screen (GUI Standard v1.2, The logo and The pre-loader): in
columns 0-7, rows 0-4; column 8 blank; the words beside it and the step lines
from row 6 all start in column 9. Mockup: docs/mockups/start-screens.png
(approved by Chris Dec 29, 2026, with "A TERMINAL FOR THE C64").

The build line beside it (Chris, Dec 29, 2026): test builds show
"BUILD 12 2026-12-29 17:50", a public release only "2026-12-29 17:50". The
build number is for us; the date and time tell two copies of one version apart
(v0.45 was replaced after it was out). The number stays in the files.

The rest, from GUI Standard v1.2 (updated the same evening):

- About always shows the number, in public releases too: Version, Build
  Number, Build Date, a row each.
- The number starts at 1 for each new version and goes up with every build.
- Every .OBJ ends with two bytes, version and build. The pre-loader checks
  both; the crash report has the build too.
- A file that doesn't belong stops the pre-loader. Public release: DOESN'T
  MATCH THIS RELEASE. Test build: IT'S FROM BUILD 104, NOT 109 (or the public
  message if it's from another version). Both then: COPY ALL THE FILES AGAIN.
- A release candidate counts as public. One switch when building picks.
