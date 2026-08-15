#!/bin/bash

stty -echo -icanon min 0 time 1 < /dev/tty
trap 'stty sane < /dev/tty; echo' EXIT

echo "Press keys one at a time. Press q to quit."
while true; do
    if read -rsn1 key < /dev/tty; then
        printf "got byte: %q\n" "$key"
        [[ "$key" == "q" ]] && break
    else
        printf "."
    fi
done