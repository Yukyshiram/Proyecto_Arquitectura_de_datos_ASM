default rel

section .data
    a dd 0x7FC00000
    b dd 2.0
    resultado_i dd 0

    fmt_bits db "Resultado empaquetado: 0x%08X", 10, 0
    fmt_float db "Resultado float: %f", 10, 0

section .text
    global main
    extern printf

main:
    mov eax, [a]
    mov ebx, [b]

    ; Casos especiales IEEE básicos
    mov ecx, eax ; A: exp_a
    shr ecx, 23
    and ecx, 0FFh

    mov edx, eax ; frac_a
    and edx, 07FFFFFh

    mov esi, ebx ; B: exp_b
    shr esi, 23
    and esi, 0FFh

    mov edi, ebx ; frac_b
    and edi, 07FFFFFh

    cmp ecx, 255 ; NaN en A
    jne .check_b_nan_inf
    cmp edx, 0
    jne .return_nan

.check_b_nan_inf:
    cmp esi, 255 ; NaN en B
    jne .check_inf_zero_combo
    cmp edi, 0
    jne .return_nan

.check_inf_zero_combo:
    mov r8d, 0 ; A es inf?
    cmp ecx, 255
    jne .a_not_inf
    cmp edx, 0
    jne .a_not_inf
    mov r8d, 1
.a_not_inf:
    mov r9d, 0 ; B es inf?
    cmp esi, 255
    jne .b_not_inf
    cmp edi, 0
    jne .b_not_inf
    mov r9d, 1
.b_not_inf:
    mov r10d, 0 ; A es cero?
    mov edx, eax
    and edx, 07FFFFFFFh
    cmp edx, 0
    jne .a_not_zero
    mov r10d, 1
.a_not_zero:
    mov r11d, 0 ; B es cero?
    mov edx, ebx
    and edx, 07FFFFFFFh
    cmp edx, 0
    jne .b_not_zero
    mov r11d, 1
.b_not_zero:
    cmp r8d, 1 ; inf * 0 = NaN
    jne .check_binf_azero
    cmp r11d, 1
    je .return_nan

.check_binf_azero:
    cmp r9d, 1
    jne .check_inf_return
    cmp r10d, 1
    je .return_nan

.check_inf_return:
    cmp r8d, 1 ; si uno es infinito, resultado infinito
    je .return_inf_xor
    cmp r9d, 1
    je .return_inf_xor
    cmp r10d, 1 ; si uno es cero, resultado cero
    je .return_zero
    cmp r11d, 1
    je .return_zero

    ; Caso normal de multiplicación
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

    or esi, 0800000h ; agregar bit implícito
    or edi, 0800000h

    add ecx, edx ; exponente resultado = exp_a + exp_b - 127
    sub ecx, 127

    ; Multiplicar mantisas 24x24 -> 48 bits en edx:eax
    ; Rango esperado: [1.0, 4.0)
    mov eax, esi
    mul edi

    test edx, 08000h ; bit 47 de edx -> bit 15
    jnz .normalize_high

    ; Caso [1,2): desplazar 23
    mov esi, edx
    shl esi, 9 ; high << 9
    mov edi, eax
    shr edi, 23 ; low >> 23
    or esi, edi
    jmp .pack_mul

.normalize_high:
    ; Caso [2,4): desplazar 24
    inc ecx
    mov esi, edx
    shl esi, 8 ; high << 8
    mov edi, eax
    shr edi, 24 ; low >> 24
    or esi, edi

.pack_mul:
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

.return_zero:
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
