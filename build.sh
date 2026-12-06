clang_flags="--target=riscv64-unknown-elf -mabi=lp64 -x assembler"

ldc_flags="-betterC --mtriple=riscv64-unknown-elf -mattr=+m,+a,+f,+d,+c --relocation-model=pic -boundscheck=off -mabi=lp64"

clang ${clang_flags} -c boot.asm -o boot.o
ldc2 ${ldc_flags} -c kernel.d cstdlib.d video.d -of=kernel.o
ld.lld -T linker.ld boot.o kernel.o -o kernel.elf