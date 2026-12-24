#!/bin/sh
s() { sh film/sheet.sh "$@" & }
s build/s1.png 00_today 01_opening 02_waiting 03_starting
s build/s2.png 04_started 05_checks 06_camera 07_developing
s build/s3.png 08_wipe 09_van 10_parts 11_sign
s build/s4.png 12_signed 13_peel0 13_peel1 13_peel2
s build/s5.png 13_peel3 14_copy 15_day 16_signal
s build/s6.png 17_sending 18_van 19_restock 21_done
wait
