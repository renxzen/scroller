default:
    @just --list

run *args:
    ./scroller {{args}}

build:
    cobc -x -O2 -free -Wall -o scroller src/scroller.cob

test:
    make test

check:
    cobc -fsyntax-only -free -Wall src/scroller.cob

install:
    make install
