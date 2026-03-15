#!/bin/bash
cd "$(dirname "$0")"
mkdir -p build
latexmk -xelatex -output-directory=build -jobname=ltm main && cp build/ltm.pdf .
