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
from row 6 all start in column 9. Mockup: docs/mockups/start-screens.png (not
approved yet).

The build line beside it (Chris, Dec 29, 2026): test builds show
"BUILD 12 2026-12-29 17:50", a public release only "2026-12-29 17:50". The
build number is for us; the date and time tell two copies of one version apart
(v0.45 was replaced after it was out). The number stays in the files.
