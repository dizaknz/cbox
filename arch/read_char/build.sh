#!/bin/bash

/c/Program\ Files/LLVM/bin/clang -std=c23 -O2 -Wall -Wextra -Wpedantic -g read_char_in_test.c -o read_c.exe
/c/Program\ Files/LLVM/bin/clang++ -std=c++17 -O2 -Wall -Wextra -g read_char_in_test.cpp -o read_cpp.exe
