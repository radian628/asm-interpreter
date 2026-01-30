server: main.asm io.asm compiler.asm compiler-defs.asm tokenizer.asm vm.asm
	nasm -f elf64 -g -F dwarf main.asm
	ld main.o -o main

clean:
	rm main.o main
