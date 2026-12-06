module video;

import cstdlib;
import kernel;

@system:
@nogc:

extern(C) void putchar(char ch){
    create_exception(cast(size_t)ch, 0,0,0,0,0,0,1);
    return;
}

@system
extern(C) void puts(const char *str){
    size_t index = 0;
    while(str[index] != 0x00){
        putchar(str[index]);
        index++;
    }
    putchar('\n');
    return;
}

@system
extern(C) void putstr(string str){
    for(size_t i = 0; i < str.length; i++){
        putchar(str[i]);
    }
    putchar('\n');
    return;
}

// Helper: print a D string slice
void printStr(const(char)[] s) @nogc nothrow {
    foreach (c; s) {
        putchar(c);
    }
}

// Helper: print a null-terminated C string
void printCStr(const(char)* s) @nogc nothrow {
    if (s is null) {
        printStr("(null)");
        return;
    }
    while (*s != '\0') {
        putchar(*s++);
    }
}

// Helper: print signed/unsigned integers in base 10 or 16
void printInt(T)(T val, uint base = 10, bool uppercase = false) @nogc nothrow {
    static if (is(T : long) && !is(T : ulong)) {
        // Handle negative numbers using unsigned magnitude to safely support T.min
        ulong uval;
        if (val < 0) {
            putchar('-');
            uval = cast(ulong)(-(val + 1)) + 1;
        } else {
            uval = cast(ulong) val;
        }
    } else {
        ulong uval = cast(ulong) val;
    }

    char[65] buf; // Enough for 64-bit binary + sign
    size_t i = 0;
    const digits = uppercase ? "0123456789ABCDEF" : "0123456789abcdef";

    if (uval == 0) {
        putchar('0');
        return;
    }

    while (uval > 0) {
        buf[i++] = digits[uval % base];
        uval /= base;
    }

    while (i > 0) {
        putchar(buf[--i]);
    }
}

// Main printf implementation
void myPrintf(Args...)(const(char)[] fmt, Args args) @nogc nothrow {
    size_t argIdx = 0;

    for (size_t i = 0; i < fmt.length; ++i) {
        if (fmt[i] != '%' || i + 1 >= fmt.length) {
            putchar(fmt[i]);
            continue;
        }

        char spec = fmt[++i];
        if (spec == '%') {
            putchar('%');
            continue;
        }

        // Match runtime argIdx against compile-time template tuple
        static foreach (idx, Arg; Args) {
            if (idx == argIdx) {
                auto val = args[idx];

                switch (spec) {
                    case 'c':
                        static if (is(Arg : dchar))
                            putchar(cast(int) val);
                        break;

                    case 's':
                        static if (is(Arg : const(char)[]))
                            printStr(val);
                        else static if (is(Arg : const(char)*))
                            printCStr(val);
                        break;

                    case 'd':
                    case 'i':
                        static if (is(Arg : long))
                            printInt(val, 10);
                        break;

                    case 'u':
                        static if (is(Arg : ulong))
                            printInt(cast(ulong) val, 10);
                        break;

                    case 'x':
                        static if (is(Arg : ulong))
                            printInt(cast(ulong) val, 16, false);
                        break;

                    case 'X':
                        static if (is(Arg : ulong))
                            printInt(cast(ulong) val, 16, true);
                        break;

                    default:
                        // Unknown specifier: print literally
                        putchar('%');
                        putchar(spec);
                        break;
                }
            }
        }
        argIdx++;
    }
}
