module video;

import cstdlib;
import kernel;
import dstdlib;
import kstdlib;

@system:
@nogc:
nothrow:

extern(C) void putchar(char ch){
    create_exception(cast(size_t)ch, 0,0,0,0,0,0,1);
    return;
}

@system
extern(C) size_t puts(const char *str){
    size_t index = 0;
    while(str[index] != 0x00){
        putchar(str[index]);
        index++;
    }
    putchar('\n');
    return index;
}

@system
extern(C) void putstr(string str){
    for(size_t i = 0; i < str.length; i++){
        putchar(str[i]);
    }
    return;
}

extern(C) void print_int(int num, size_t digits){
    bool neg = false;
    if(num < 0){
        neg = true;
        num = num * (-1);
    }

    if(num == 0 && digits != 0){
        return;
    }
    else{
        size_t r = num%10;
        if(neg){
            putchar('-');
        }
        print_int(num/10, digits + 1);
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

extern(C) void print_uint(uint num, size_t digits){
    if(num == 0 && digits != 0){
        return;
    }
    else{
        size_t r = num%10;
        print_int(num/10, digits + 1);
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