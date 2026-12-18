module dstdlib;

import kstdlib;

@nogc:
nothrow:
extern(C):
@live:

struct PAIRS(T){
    T a;
    T b;
}

struct DYNAMIC_PAIR(T, U){
    T a;
    U b;
}

T SWAP(T)(T a){
    T x = 0;
    for(int i = 0; i < T.sizeof; i++){
        x = x << 8;
        x = x + (a&0xFF);
        a = a >> 8;
    }
    return x;
}