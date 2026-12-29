#!/usr/bin/env bash
# The way through the browser, on a computer: the app presses Google, waits on
# the screen of the browser, and comes back when the person refuses there.
set -uo pipefail
L=reports/log.txt
until_said() { for i in $(seq 1 "$2"); do grep -q "$1" $L && return; sleep 1; done; echo "never said: $1"; grep CHECK $L; exit 1; }
until_said "CHECK pressing" 120
until_said "CHECK screen=browser" 30
sleep 4; $SHOT reports/browser.png
port=$(lsof -a -p "$APP" -iTCP@127.0.0.1 -sTCP:LISTEN -P -n | sed -n 's/.*127.0.0.1:\([0-9]*\) .*/\1/p' | head -1)
[ -n "$port" ] || { echo "nothing listens"; exit 1; }
curl -s "http://127.0.0.1:$port/?error=access_denied" -o reports/page.html -w '%{http_code}\n'
sleep 3; $SHOT reports/after.png
grep CHECK $L
grep CHECK $L | tail -1 | grep -q "screen=create news=null window=false email=nour@example.com" || { echo "the form is not as it was"; exit 1; }
if curl -s -m 3 "http://127.0.0.1:$port/" > /dev/null; then echo "still listens"; exit 1; fi
kill -0 "$APP" && echo "all as it should be"
