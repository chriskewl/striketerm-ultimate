#!/bin/sh
# crsyms.sh STU.LBL: the program's labels the crash screen (crash.asm) uses, as m_...
for n in irqfb palok palnow online hangup moff oldturbo inidir svon x2off xbk rph ovcur sbon end_of_program; do
    v=$(sed -n "s/^[[:space:]]*$n[[:space:]]*= \(\$[0-9a-f]*\).*/\1/p" "$1" | head -1)
    [ -n "$v" ] || { echo "crsyms: no label $n" >&2; exit 1; }
    [ $n = end_of_program ] && n=end
    echo "m_$n = $v"
done
