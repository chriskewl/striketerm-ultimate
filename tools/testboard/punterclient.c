/* A Punter client for the test board's self-test: CCGMS Future's test copy
 * of CGTerm's punter.c (test/punter.c in github.com/mist64/ccgmsterm, BSD
 * 2-Clause, Per Olofsson and Michael Steil) does the protocol; this file is
 * only its byte I/O, on stdin/stdout with real timeouts.
 *
 *   punterclient recv OUTFILE     receive one file
 *   punterclient send INFILE      send one file
 *
 * Build: cc -o punterclient punterclient.c punter.c
 */
#include <poll.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>

extern int punter_xmit(void *data, int len);
extern int punter_recv(void);

int _inbyte(unsigned short timeout) {
    struct pollfd p = { 0, POLLIN, 0 };
    unsigned char c;
    if (poll(&p, 1, timeout) <= 0) return -1;
    if (read(0, &c, 1) != 1) return -1;
    return c;
}

void _outbyte(int c) {
    unsigned char b = (unsigned char)c;
    if (write(1, &b, 1) != 1) exit(2);
}

static FILE *out;

int xfer_save_data(unsigned char *data, int length) {
    return fwrite(data, 1, length, out) == (size_t)length;
}

int main(int argc, char **argv) {
    if (argc != 3) return 1;
    if (!strcmp(argv[1], "recv")) {
        out = fopen(argv[2], "wb");
        if (!out) return 1;
        int ok = punter_recv();
        fclose(out);
        return ok ? 0 : 3;
    }
    FILE *f = fopen(argv[2], "rb");
    if (!f) return 1;
    static unsigned char buf[1 << 20];
    int n = fread(buf, 1, sizeof buf, f);
    fclose(f);
    return punter_xmit(buf, n) ? 0 : 3;
}
