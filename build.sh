clang_flags="--target=riscv32-unknown-elf -mabi=ilp32 -x assembler"

ldc_flags="-betterC --mtriple=riscv32-unknown-elf -preview=dip1000 -mattr=+m,+a,+f,+d,+c --relocation-model=pic -boundscheck=off -mabi=ilp32"

cd src

clang ${clang_flags} -c boot.asm -o boot.o
clang ${clang_flags} -c trap_handler.asm -o trap_handler.o
clang ${clang_flags} -c pages.asm -o pages.o
clang ${clang_flags} -c helpers.asm -o helpers.o

#more for the bootloader
#pointed out by gemini: the ldc2 compiler attempts to load addresses in kpage before math starts. 
ldc2 ${ldc_flags} --relocation-model=static -c kpage.d -of=kpage.o

#we removed fdt.d and added kfdt.d
ldc2 ${ldc_flags} -c kernel.d cstdlib.d kstdlib.d kmemory.d pages.d processes.d kthread.d dstdlib.d video.d kfdt.d trap_handler.d rootprocess.d -of=kernel.o
ld.lld -T linker.ld boot.o kernel.o kpage.o trap_handler.o pages.o helpers.o -o kernel.elf

rm -rf *.o

cd ..

mv src/kernel.elf kernel.elf