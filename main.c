#include <stdio.h>
#include <stdint.h>

typedef union {
    float f;
    uint32_t u;
} FloatBits;

extern float sumar_fp(float a, float b);
extern float restar_fp(float a, float b);
extern float multiplicar_fp(float a, float b);
extern float dividir_fp(float a, float b);

static void print_result(const char *nombre, float valor) {
    FloatBits r;
    r.f = valor;
    printf("\n%s\n", nombre);
    printf("Resultado float: %f\n", r.f);
    printf("Resultado empaquetado: 0x%08X\n\n", r.u);
}

int main(void) {
    int opcion;
    float a, b, r;

    do {
        printf("| ------------------ SKL ------------------ |\n");
        printf(" Calculadora de Punto Flotante (Assembly IEEE 754)\n");
        printf("| ------------------ --- ------------------ |\n");
        printf("1. Suma\n");
        printf("2. Resta\n");
        printf("3. Multiplicacion\n");
        printf("4. Division\n");
        printf("0. Salir\n");
        printf("Selecciona una opcion: ");

        if (scanf("%d", &opcion) != 1) {
            printf("Entrada invalida.\n");
            return 1;
        }

        if (opcion == 0) {
            printf("Saliendo...\n");
            break;
        }

        if (opcion < 0 || opcion > 4) {
            printf("Opcion invalida.\n\n");
            continue;
        }

        printf("Ingresa A: ");
        if (scanf("%f", &a) != 1) {
            printf("Entrada invalida para A.\n");
            return 1;
        }

        printf("Ingresa B: ");
        if (scanf("%f", &b) != 1) {
            printf("Entrada invalida para B.\n");
            return 1;
        }

        switch (opcion) {
            case 1:
                r = sumar_fp(a, b);
                print_result("SUMA", r);
                break;
            case 2:
                r = restar_fp(a, b);
                print_result("RESTA", r);
                break;
            case 3:
                r = multiplicar_fp(a, b);
                print_result("MULTIPLICACION", r);
                break;
            case 4:
                r = dividir_fp(a, b);
                print_result("DIVISION", r);
                break;
        }

    } while (1);

    return 0;
}
