import video;
import processes.d;
import kstdlib;

extern(C):
@nogc:
nothrow:

struct INTERRUPT_INFO{
    size_t s0;
    size_t s1;
    size_t s2;
    size_t s3;
    size_t s4;
    size_t s5;
    size_t s6;
    size_t s7;
    size_t s8;
    size_t s9;
    size_t s10;
    size_t s11;

    size_t a0;
    size_t a1;
    size_t a2;
    size_t a3;
    size_t a4;
    size_t a5;
    size_t a6;
    size_t a7;

    size_t t0;
    size_t t1;
    size_t t2;
    size_t t3;
    size_t t4;
    size_t t5;
    size_t t6;

    size_t gp;
    size_t tp;
    size_t ra;

    size_t ORIGIN_SP;
    size_t sepc;
    size_t sstatus;
    size_t sscratch;
};

@system
void HANDLE_INTERRUPT(size_t scause, size_t stval, const INTERRUPT_INFO* information){
    size_t code = scause & 0x07FFFFFFF; //we'll think about this later
    switch(scause){
        case 5:
            //in this case, I should also provide the page table pointer as well;
            void *page_table = ROSRunScheduler(size_t stval, const INTERRUPT_INFO* information);
            break;
        default:
            putstr("CRITICAL: THE OPERATING SYSTEM HAS ENCOUNTERED AN UNRECOVERABLE INTERRUPT\n");
            putstr("SCAUSE: ");
            print_uint(scause);
            putchar('\n');

            //print information
            putstr("S0: ");
            print_uint(information.s0);
            putchar('\n');

            putstr("S1: ");
            print_uint(information.s1);
            putchar('\n');

            putstr("S2: ");
            print_uint(information.s2);
            putchar('\n');

            putstr("S3: ");
            print_uint(information.s3);
            putchar('\n');

            putstr("S4: ");
            print_uint(information.s4);
            putchar('\n');

            putstr("S5: ");
            print_uint(information.s5);
            putchar('\n');
            
            putstr("S6: ");
            print_uint(information.s6);
            putchar('\n');

            putstr("S7: ");
            print_uint(information.s7);
            putchar('\n');

            putstr("S8: ");
            print_uint(information.s8);
            putchar('\n');

            putstr("S9: ");
            print_uint(information.s9);
            putchar('\n');

            putstr("S10: ");
            print_uint(information.s10);
            putchar('\n');

            putstr("S11: ");
            print_uint(information.s11);
            putchar('\n');



            putstr("A0: ");
            print_uint(information.a0);
            putchar('\n');

            putstr("A1: ");
            print_uint(information.a1);
            putchar('\n');
            
            putstr("A2: ");
            print_uint(information.a2);
            putchar('\n');

            putstr("A3: ");
            print_uint(information.a3);
            putchar('\n');

            putstr("A4: ");
            print_uint(information.a4);
            putchar('\n');

            putstr("A5: ");
            print_uint(information.a5);
            putchar('\n');

            putstr("A6: ");
            print_uint(information.a6);
            putchar('\n');

            putstr("A7: ");
            print_uint(information.a7);
            putchar('\n');



            putstr("T0: ");
            print_uint(information.t0);
            putchar('\n');

            putstr("T1: ");
            print_uint(information.t1);
            putchar('\n');
            
            putstr("T2: ");
            print_uint(information.t2);
            putchar('\n');

            putstr("T3: ");
            print_uint(information.t3);
            putchar('\n');

            putstr("T4: ");
            print_uint(information.t4);
            putchar('\n');

            putstr("T5: ");
            print_uint(information.t5);
            putchar('\n');

            putstr("T6: ");
            print_uint(information.t6);
            putchar('\n');



            putstr("GP: ");
            print_uint(information.gp);
            putchar('\n');

            putstr("TP: ");
            print_uint(information.tp);
            putchar('\n');
            
            putstr("RA: ");
            print_uint(information.ra);
            putchar('\n');

            

            putstr("SP: ");
            print_uint(information.ORIGIN_SP);
            putchar('\n');

            putstr("SEPC: ");
            print_uint(information.sepc);
            putchar('\n');
            
            putstr("SSTATUS: ");
            print_uint(information.sstatus);
            putchar('\n');

            putstr("SSCRATCH: ");
            print_uint(information.sscratch);
            putchar('\n');

            putstr("STVAL: ");
            print_uint(stval);
            putchar('\n');

            PANIC("Unrecoverable interrupt passed\n");

            break;
    }

    return;
}