module root_process;

import cstdlib;
import dstdlib;
import kstdlib;
import video;

extern(C):
@nogc:
nothrow:
@trusted:
@live:

void root_process(){
    putstr("Root process created");
    return;
}