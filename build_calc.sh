#!/bin/bash
nasm -f elf64 fp_ops.asm -o fp_ops.o || exit 1
gcc -c main.c -o main.o || exit 1
gcc -no-pie main.o fp_ops.o -o calculadora_fp || exit 1
./calculadora_fp
