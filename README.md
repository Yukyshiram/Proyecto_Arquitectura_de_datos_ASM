
<div id="header" align="center">
    <img src="https://github.com/Yukyshiram/Recursos_Narwhal_Project/blob/main/Im_JVallejo.jpeg?raw=true" width="200" style="border-radius: 50%;"/>
    <h1 align="center">Hola, soy Jesús Vallejo! 👋</h1>
    <h3 align="center">🚀 Full Stack Developer | 🎨 UI/UX Designer | 🧠 Project Manager </h3>

    Las malas ideas siempre son las mejores.
    ~Im_JVallejo
</div>

# Calculadora de Punto Flotante en Ensamblador (IEEE 754)

## Descripción

Este proyecto consiste en la implementación de una calculadora de punto flotante en precisión simple (32 bits), utilizando algoritmos manuales en ensamblador x86-64, integrados con una interfaz en lenguaje C.

El objetivo principal es comprender el funcionamiento interno de las operaciones aritméticas en punto flotante, basadas en el estándar IEEE 754, simulando el comportamiento de una Unidad de Punto Flotante (FPU) de manera simplificada.

## Objetivos

- Comprender la representación de números en punto flotante (IEEE 754).
- Implementar manualmente las operaciones básicas:
  - Suma
  - Resta
  - Multiplicación
  - División
- Manejar casos especiales:
  - Cero
  - Infinito
  - NaN (Not a Number)
- Integrar ensamblador con C.
- Validar resultados mediante pruebas.

## Tecnologías utilizadas

- NASM (Netwide Assembler)
- GCC
- Lenguaje C
- Arquitectura x86-64
- Sistema Linux (WSL Ubuntu)

## Representación IEEE 754

Cada número de punto flotante de 32 bits se representa como:

| Campo | Bits |
|-------|------|
| Signo | 1 |
| Exponente | 8 |
| Mantisa | 23 |

La forma general es:

$$(-1)^s \cdot 1.m \cdot 2^{(e-127)}$$

## Estructura del proyecto

| Archivo | Descripción |
|---------|-------------|
| `main.c` | Interfaz en C con menú y entrada de usuario |
| `fp_ops.asm` | Operaciones en ensamblador (suma, resta, mult, div) |
| `build_calc.sh` | Script para compilar la calculadora completa |
| `run_asm.sh` | Script para ejecutar archivos ASM individuales |
| | **Versiones individuales de operaciones** |
| `suma_ieee_basica.asm` | Implementación de suma IEEE 754 |
| `resta_ieee_basica.asm` | Implementación de resta IEEE 754 |
| `multiplicacion_ieee_basica.asm` | Implementación de multiplicación IEEE 754 |
| `division_ieee_basica.asm` | Implementación de división IEEE 754 |
| `README.md` | Documentación del proyecto |

## 🔧 Compilación y ejecución

### Método recomendado

```bash
./build_calc.sh
```

### Método manual

```bash
nasm -f elf64 fp_ops.asm -o fp_ops.o
gcc -c main.c -o main.o
gcc -no-pie main.o fp_ops.o -o calculadora_fp
./calculadora_fp
```

## Uso

Al ejecutar el programa, se muestra un menú:

```
1. Suma
2. Resta
3. Multiplicacion
4. Division
0. Salir
```

El usuario debe ingresar:

1. Opción deseada
2. Valor A
3. Valor B

El programa mostrará:

- Resultado en formato decimal
- Representación binaria (hexadecimal IEEE 754)

## ⚡ Ejemplo de uso

```
Selecciona una opcion: 1
Ingresa A: 10.5
Ingresa B: 2.25

SUMA
Resultado float: 12.750000
Resultado empaquetado: 0x414C0000
```

## Operaciones implementadas

### Suma

- Alineación de exponentes
- Suma/resta de mantisas según signo
- Normalización
- Reempaquetado

### Resta

Se implementa como:

$$A - B = A + (-B)$$

Invirtiendo el bit de signo del segundo operando.

### Multiplicación

- Signo: XOR
- Exponente: suma menos bias (127)
- Mantisa: multiplicación de 24 bits
- Normalización

### División

- Signo: XOR
- Exponente: resta más bias
- Mantisa: división con desplazamiento previo
- Normalización

## Casos especiales manejados

- NaN
- +∞ y -∞
- 0
- ∞ * 0 → NaN
- 0 / 0 → NaN
- x / 0 → ∞
- x / ∞ → 0

## Limitaciones

Esta implementación es didáctica, por lo tanto no incluye:

- Redondeo IEEE 754 completo
- Guard, round y sticky bits
- Soporte completo para subnormales
- Manejo de excepciones IEEE formales

## Resultados

Las pruebas realizadas muestran resultados consistentes con el comportamiento esperado del estándar IEEE 754 en la mayoría de los casos comunes.

## Conclusión

Se logró implementar una simulación funcional de las operaciones de punto flotante en ensamblador, comprendiendo a profundidad:

- Representación binaria
- Manipulación de bits
- Algoritmos internos de la FPU

Este proyecto demuestra cómo operaciones aparentemente simples requieren múltiples pasos a nivel de arquitectura.

## Observaciones finales

Este proyecto puede extenderse con:

- Soporte completo IEEE 754
- Redondeo formal
- Subnormales
- Interfaz gráfica
- Soporte para doble precisión (64 bits)

## Nota

Este proyecto está orientado al aprendizaje profundo de arquitectura de computadoras y no a reemplazar implementaciones optimizadas del hardware real.
