module video;

import cstdlib;
import kernel;
import dstdlib;
import kstdlib;
import std.traits : isPointer, isSigned, isUnsigned, isIntegral, isFloatingPoint; 

@nogc:
nothrow:
@live:

@trusted
extern(C) void putchar(char ch){
    create_exception(cast(size_t)ch, 0,0,0,0,0,0,1);
    return;
}

@trusted
extern(C) size_t puts(const char *str){
    size_t index = 0;
    while(str[index] != 0x00){
        putchar(str[index]);
        index++;
    }
    putchar('\n');
    return index;
}

@safe
extern(C) void putstr(string str){
    for(size_t i = 0; i < str.length; i++){
        putchar(str[i]);
    }
    return;
}

@safe
extern(C) void print_int(int num){
    bool neg = false;
    if(num < 0){
        neg = true;
        num = num * (-1);
    }

    if(num == 0){
        return;
    }
    else{
        size_t r = num%10;
        if(neg){
            putchar('-');
        }
        print_int(num/10);
        switch(r){
            case 0:
                putchar('0');
                break;
            case 1:
                putchar('1');
                break;
            case 2:
                putchar('2');
                break;
            case 3:
                putchar('3');
                break;
            case 4:
                putchar('4');
                break;
            case 5:
                putchar('5');
                break;
            case 6:
                putchar('6');
                break;
            case 7:
                putchar('7');
                break;
            case 8:
                putchar('8');
                break;
            case 9:
                putchar('9');
                break;
            default:
                WARNING("Could not convert number!");
        }
        return;
    }
}

@safe
extern(C) void print_uint(uint num){
    if(num == 0){
        return;
    }
    else{
        size_t r = num%10;
        print_uint(num/10);
        switch(r){
            case 0:
                putchar('0');
                break;
            case 1:
                putchar('1');
                break;
            case 2:
                putchar('2');
                break;
            case 3:
                putchar('3');
                break;
            case 4:
                putchar('4');
                break;
            case 5:
                putchar('5');
                break;
            case 6:
                putchar('6');
                break;
            case 7:
                putchar('7');
                break;
            case 8:
                putchar('8');
                break;
            case 9:
                putchar('9');
                break;
            default:
                WARNING("Could not convert number!");
        }
        return;
    }
}

//evaluates
@safe
void println(Args...)(Args args){
    foreach(arg; args){
        static assert(!isPointer!(typeof(arg)), "Cannot pass pointers to println(...)");
        static assert(!isFloatingPoint!(typeof(arg)), "Cannot pass floating points to println(...)");
    }

    foreach(arg; args){
        static if(is(typeof(arg) == string)){
            putstr(arg);
        }
        else static if(isUnsigned!(typeof(arg))){
            print_uint(arg);
        }
        else{
            print_int(arg);
        }
    }

    putchar('\n');
    return;
}