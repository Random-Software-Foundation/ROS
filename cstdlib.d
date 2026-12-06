module cstdlib;

@nogc:
@system:

void *memcpy(void *dest, void *source, size_t n){
    for(size_t i = 0; i<n; i++){
        (cast(char *)dest)[i] = (cast(char *)source)[i];
    }
    return dest;
}

void *memset(void *dest, ubyte set, size_t n){
    for(size_t i = 0; i<n; i++){
        (cast(char *)dest)[i] = set;
    }
    return dest;
}
void *memmove(void *dest, void *source, size_t n){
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

int memcmp(void *dest, void *source, size_t n){
    size_t index = 0;
    for(size_t i = 0; i<n; i++){
        if((cast(char *)dest)[i] != (cast(char *)source)[i]){
            index = i;
            break;
        }
    }

    return (cast(char *)dest)[index] - (cast(char *)source)[index];
}