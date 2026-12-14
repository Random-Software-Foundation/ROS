module cstdlib;

@nogc:
@system:
nothrow:
extern(C):
@live:

extern(C) void *memcpy(void *dest, void *source, size_t n){
    for(size_t i = 0; i<n; i++){
        (cast(char *)dest)[i] = (cast(char *)source)[i];
    }
    return dest;
}

extern(C) void *memset(void *dest, int set, size_t n){
    ubyte sset = cast(ubyte)(set & 0xFF);
    for(size_t i = 0; i<n; i++){
        (cast(char *)dest)[i] = sset;
    }
    return dest;
}
extern(C) void *memmove(void *dest, void *source, size_t n){
    if(cast(size_t)dest < cast(size_t)source){
        for(size_t i = 0; i<n; i++){
            (cast(char *)dest)[i] = (cast(char *)dest)[i];
        }
    }
    else{
        for(size_t i = n - 1; i >= 0; i++){
            (cast(char *)dest)[i] = (cast(char *)dest)[i];
        }
    }
    
    return dest;
}

extern(C) int memcmp(void *dest, void *source, size_t n){
    size_t index = 0;
    for(size_t i = 0; i<n; i++){
        if((cast(char *)dest)[i] != (cast(char *)source)[i]){
            index = i;
            break;
        }
    }

    return (cast(char *)dest)[index] - (cast(char *)source)[index];
}

extern(C) size_t strlen(char *src){
    size_t i = 0;
    for(; src[i] != 0x00; i++){}
    return i;
}

extern(C) int strcmp(void *dest, void *source){
    size_t index = 0;
    for(size_t i = 0; (cast(char *)dest)[i] != 0 && (cast(char *)source)[i] != 0; i++){
        if((cast(char *)dest)[i] != (cast(char *)source)[i]){
            index = i;
            break;
        }
    }

    return (cast(char *)dest)[index] - (cast(char *)source)[index];
}