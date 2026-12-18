module cstdlib;

@nogc:
nothrow:
extern(C):
@live:

@trusted
extern(C) void *memcpy(void *dest, void *source, size_t n){
    for(size_t i = 0; i<n; i++){
        (cast(char *)dest)[i] = (cast(char *)source)[i];
    }
    return dest;
}

@trusted
extern(C) void *memset(void *dest, int set, size_t n){
    ubyte sset = cast(ubyte)(set & 0xFF);
    for(size_t i = 0; i<n; i++){
        (cast(char *)dest)[i] = sset;
    }
    return dest;
}

@trusted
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

@trusted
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

@trusted
extern(C) size_t strlen(char *src){
    size_t i = 0;
    for(; src[i] != 0x00; i++){}
    return i;
}

@trusted
extern(C) int strcmp(void *dest, void *source){
    size_t index = 0;

    size_t save;
    for(size_t i = 0; (cast(char *)dest)[i] != 0 && (cast(char *)source)[i] != 0; i++){
        if(((cast(char *)dest)[i] != (cast(char *)source)[i]) || (cast(char *)dest)[i + 1] == 0x00 || (cast(char *)source)[i + 1] == 0x00){
            index = i + 1;
            goto leave;
        }
    }

    leave:

    //if destination length is less than source, then it must be negative and therefore comes first
    //produces negative numbers
    //if index is larger than source, and index is less than destination, then this op should be positive
    if(index > strlen(cast(char*)source) || index > strlen(cast(char*)dest)){
        return cast(int)((strlen(cast(char *)dest) - index) & cast(size_t)uint.max);
    }

    return cast(int)((cast(char *)dest)[index] - (cast(char *)source)[index]);
}