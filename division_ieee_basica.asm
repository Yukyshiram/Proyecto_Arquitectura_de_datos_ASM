default rel

section .data
    a dd 2.0
    b dd 0x7F800000
    resultado_i dd 0

    fmt_bits db "Resultado empaquetado: 0x%08X", 10, 0
    fmt_float db "Resultado float: %f", 10, 0

section .text
    global main
    extern printf

main:
    mov eax, [a]
    mov ebx, [b]

    ; Analisis preliminar de A y B
    ; exp_a -> ecx, frac_a -> edx
    mov ecx, eax
    shr ecx, 23
    and ecx, 0FFh

    mov edx, eax
    and edx, 07FFFFFh ; frac_a

    ; exp_b -> esi, frac_b -> edi
    mov esi, ebx
    shr esi, 23
    and esi, 0FFh

    mov edi, ebx
    and edi, 07FFFFFh

    ; A es NaN?
    cmp ecx, 255
    jne .check_b_nan
    cmp edx, 0
    jne .return_nan

.check_b_nan:
    ; B es NaN?
    cmp esi, 255
    jne .classify_inf_zero
    cmp edi, 0
    jne .return_nan

.classify_inf_zero:
    ; Flags: r8d=inf_a, r9d=inf_b, r10d=zero_a, r11d=zero_b

    xor r8d, r8d
    xor r9d, r9d
    xor r10d, r10d
    xor r11d, r11d

    ; A inf?
    cmp ecx, 255
    jne .check_b_inf
    cmp edx, 0
    jne .check_b_inf
    mov r8d, 1 ; A es infinito

.check_b_inf:
    ; B inf?
    cmp esi, 255
    jne .check_a_zero
    cmp edi, 0
    jne .check_a_zero
    mov r9d, 1 ; B es infinito

.check_a_zero:
    ; A cero?
    mov edx, eax
    and edx, 07FFFFFFFh
    cmp edx, 0
    jne .check_b_zero
    mov r10d, 1 ; A es cero

.check_b_zero:
    ; B cero?
    mov edx, ebx
    and edx, 07FFFFFFFh
    cmp edx, 0
    jne .special_cases
    mov r11d, 1 ; B es cero

.special_cases:
    cmp r8d, 1 ; inf / inf = NaN
    jne .check_0_div_0
    cmp r9d, 1
    je .return_nan

.check_0_div_0:
    cmp r10d, 1 ; 0 / 0 = NaN
    jne .check_x_div_0
    cmp r11d, 1
    je .return_nan

.check_x_div_0:
    cmp r11d, 1 ; x / 0 = inf
    jne .check_0_div_x
    jmp .return_inf_xor

.check_0_div_x:
    cmp r10d, 1 ; 0 / x = 0
    jne .check_inf_div_x
    jmp .return_zero_xor

.check_inf_div_x:
    cmp r8d, 1 ; inf / x = inf
    jne .check_x_div_inf
    jmp .return_inf_xor

.check_x_div_inf:
    cmp r9d, 1 ; x / inf = 0
    jne .normal_div
    jmp .return_zero_xor

.normal_div:
    ; Caso normal de división
    mov eax, [a]
    mov ebx, [b]

    mov r8d, eax ; signo_a
    shr r8d, 31
    and r8d, 1

    mov r9d, ebx ; signo_b
    shr r9d, 31
    and r9d, 1

    mov r10d, r8d ; signo_resultado = signo_a XOR signo_b
    xor r10d, r9d

    mov ecx, eax ; exp_a
    shr ecx, 23
    and ecx, 0FFh

    mov edx, ebx ; exp_b
    shr edx, 23
    and edx, 0FFh

    mov esi, eax ; frac_a
    and esi, 07FFFFFh

    mov edi, ebx ; frac_b
    and edi, 07FFFFFh

    or esi, 0800000h ; agregar bit implícito a mantisa_a
    or edi, 0800000h ; agregar bit implícito a mantisa_b

    sub ecx, edx ; exponente resultado = exp_a - exp_b + 127
    add ecx, 127

    ; División de mantisas: quotient = (mant_a << 23) / mant_b
    mov eax, esi
    xor edx, edx
    shld edx, eax, 23
    shl eax, 23
    div edi ; eax = cociente de 24+ bits aprox
    mov esi, eax ; mantisa temporal

    ; Normalización: mantisa debe estar en [1.0, 2.0)
    cmp esi, 0
    je .underflow_to_zero

.left_normalize:
    cmp esi, 0800000h ; si < 0x800000, desplazar izquierda
    jae .check_right_normalize
    shl esi, 1
    dec ecx
    jmp .left_normalize

.check_right_normalize:
    cmp esi, 01000000h ; si >= 0x1000000, desplazar derecha
    jb .pack_div
    shr esi, 1
    inc ecx
    jmp .check_right_normalize

.pack_div:
    cmp ecx, 255 ; overflow básico
    jae .overflow_to_inf
    cmp ecx, 0 ; underflow básico
    jle .underflow_to_zero

    and esi, 07FFFFFh ; quitar bit implícito

    mov eax, r10d ; empaquetar
    shl eax, 31
    shl ecx, 23
    or eax, ecx
    or eax, esi

    mov [resultado_i], eax
    jmp .print_result

.return_inf_xor:
    mov eax, [a]
    shr eax, 31
    and eax, 1
    mov ebx, [b]
    shr ebx, 31
    and ebx, 1
    xor eax, ebx ; calcular signo
    shl eax, 31
    or eax, 07F800000h ; infinito
    mov [resultado_i], eax
    jmp .print_result

.return_zero_xor:
    mov eax, [a]
    shr eax, 31
    and eax, 1
    mov ebx, [b]
    shr ebx, 31
    and ebx, 1
    xor eax, ebx ; calcular signo
    shl eax, 31
    mov [resultado_i], eax
    jmp .print_result

.overflow_to_inf:
    mov eax, r10d
    shl eax, 31
    or eax, 07F800000h ; infinito
    mov [resultado_i], eax
    jmp .print_result

.underflow_to_zero:
    mov eax, r10d
    shl eax, 31
    mov [resultado_i], eax
    jmp .print_result

.return_nan:
    mov dword [resultado_i], 07FC00000h ; NaN
    jmp .print_result

.print_result:
    lea rdi, [fmt_bits]
    mov esi, [resultado_i]
    xor eax, eax
    sub rsp, 8
    call printf ; imprimir bits empaquetados
    add rsp, 8

    movss xmm0, [resultado_i]
    cvtss2sd xmm0, xmm0
    lea rdi, [fmt_float]
    mov eax, 1
    sub rsp, 8
    call printf ; imprimir como float
    add rsp, 8

    xor eax, eax
    ret

section .note.GNU-stack noalloc noexec nowrite progbits
