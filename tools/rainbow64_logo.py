"""Rainbow-64 logo: pixel art -> screen codes (quarter blocks, reverse for 3/4 blocks)."""
# quadrant bits: 8=UL 4=UR 2=LL 1=LR  -> (screen code, reverse)
Q = {0:(32,0), 8:(126,0), 4:(124,0), 2:(123,0), 1:(108,0), 12:(98,1), 3:(98,0), 10:(97,0), 5:(97,1),
     9:(127,0), 6:(127,1), 15:(32,1), 7:(126,1), 11:(124,1), 13:(123,1), 14:(108,1)}
SIX  = [".####.", "##....", "#####.", "##..##", "##..##", ".####."]
FOUR = ["..###.", ".####.", "##.##.", "######", "...##.", "...##."]
STRIPES = [2, 8, 7, 5, 14]          # red, orange, yellow, green, light blue
def cells(art, colour):
    out = []
    for r in range(0, 6, 2):
        row = []
        for c in range(0, 6, 2):
            b = (8 if art[r][c] == '#' else 0) | (4 if art[r][c+1] == '#' else 0) \
              | (2 if art[r+1][c] == '#' else 0) | (1 if art[r+1][c+1] == '#' else 0)
            code, rev = Q[b]; row.append((code | (128 if rev else 0), colour))
        out.append(row)
    return out
def logo():
    rows = [[] for _ in range(3)]
    for col in STRIPES:
        for r in range(3): rows[r].append((97, col))       # left half block
    for r in range(3): rows[r].append((32, 1))
    for digit, colour in ((SIX, 1), (FOUR, 15)):
        for r, row in enumerate(cells(digit, colour)): rows[r] += row
    return rows      # 3 rows x 12 cells of (screen code, colour)
