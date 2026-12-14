clang_flags="--target=riscv32-unknown-elf -mabi=ilp32 -x assembler"

ldc_flags="-betterC --mtriple=riscv32-unknown-elf -preview=dip1000 -mattr=+m,+a,+f,+d,+c --relocation-model=pic -boundscheck=off -mabi=ilp32"

cd src

clang ${clang_flags} -c boot.asm -o boot.o
clang ${clang_flags} -c trap_handler.asm -o other.o
#we removed fdt.d and added kfdt.d
ldc2 ${ldc_flags} -c kernel.d cstdlib.d kstdlib.d dstdlib.d video.d kfdt.d trap_handler.d -of=kernel.o
ld.lld -T linker.ld boot.o kernel.o other.o -o kernel.elf

rm -rf *.o

cd ..

mv src/kernel.elf kernel.elf