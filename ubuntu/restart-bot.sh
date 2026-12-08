#!/bin/bash
# Tắt riêng MaaPetit + WebView2 của nó (không đụng game), rồi mở lại.
pkill -f '[M]aaPetit.exe'; pkill -f '[m]sedgewebview2'
sleep 5
exec setsid "$(dirname "$0")/run-maapetit.sh" </dev/null >/dev/null 2>&1
