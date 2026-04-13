default rel

section .data
    a dd 0.0
    b dd 2.5
    resultado_i dd 0

    fmt_bits db "Resultado empaquetado: 0x%08X", 10, 0
    fmt_float db "Resultado float: %f", 10, 0

section .text
    global main
    extern printf

main:
    ; eax = a, ebx = b
    mov eax, [a]
    mov ebx, [b]

    ; Casos especiales IEEE básicos: revisar si A es NaN o infinito
    mov ecx, eax
    shr ecx, 23
    and ecx, 0FFh ; exp_a

    mov edx, eax
    and edx, 07FFFFFh ; frac_a

    cmp ecx, 255
    jne .check_b_special
    cmp edx, 0
    jne .return_nan ; A es NaN
    jmp .a_is_inf ; A es infinito

.check_b_special:
    mov ecx, ebx
    shr ecx, 23
    and ecx, 0FFh ; exp_b

    mov edx, ebx
    and edx, 07FFFFFh ; frac_b

    cmp ecx, 255
    jne .check_zeros
    cmp edx, 0
    jne .return_nan ; B es NaN
    jmp .b_is_inf ; B es infinito

.check_zeros:
    mov ecx, eax
    and ecx, 07FFFFFFFh ; si A es cero, devolver B
    cmp ecx, 0
    je .return_b

    mov ecx, ebx
    and ecx, 07FFFFFFFh ; si B es cero, devolver A
    cmp ecx, 0
    je .return_a

    jmp .normal_sum

.a_is_inf:
    mov ecx, ebx
    shr ecx, 23
    and ecx, 0FFh

    mov edx, ebx
    and edx, 07FFFFFh

    cmp ecx, 255
    jne .return_a ; A es infinito, B no es especial
    cmp edx, 0
    jne .return_nan ; B es NaN

    mov ecx, eax
    shr ecx, 31 ; sign_a
    mov edx, ebx
    shr edx, 31 ; sign_b

    cmp ecx, edx
    jne .return_nan ; +inf + -inf = NaN
    jmp .return_a ; mismo signo

.b_is_inf:
    ; si B es inf y A no era especial
    jmp .return_b

.normal_sum:
    mov eax, [a]
    mov ebx, [b]

    mov r8d, eax ; signo_a
    shr r8d, 31
    and r8d, 1

    mov r9d, ebx ; signo_b
    shr r9d, 31
    and r9d, 1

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

    cmp ecx, 0 ; agregar bit implicito solo a normalizados
    je .skip_hidden_a
    or esi, 0800000h
.skip_hidden_a:
    cmp edx, 0
    je .skip_hidden_b
    or edi, 0800000h
.skip_hidden_b:

    ; =========================================
    ; Alinear exponentes
    ; =========================================
.align_loop:
    cmp ecx, edx
    je .aligned
    ja .a_exp_bigger
    shr esi, 1
    inc ecx
    jmp .align_loop

.a_exp_bigger:
    shr edi, 1
    inc edx
    jmp .align_loop

.aligned:
    cmp r8d, r9d ; signos iguales o distintos
    je .same_sign

    cmp esi, edi ; signos distintos: resta
    jae .a_ge_b
    sub edi, esi
    mov esi, edi
    mov r10d, r9d
    jmp .normalize_after_sub

.a_ge_b:
    sub esi, edi
    mov r10d, r8d
    jmp .normalize_after_sub

.same_sign:
    add esi, edi
    mov r10d, r8d
    cmp esi, 01000000h ; carry
    jb .pack_result
    shr esi, 1
    inc ecx
    jmp .pack_result

.normalize_after_sub:
    cmp esi, 0
    jne .left_normalize
    mov dword [resultado_i], 0
    jmp .print_result

.left_normalize:
.left_loop:
    cmp ecx, 0
    je .underflow_to_zero
    cmp esi, 0800000h
    jae .pack_result
    shl esi, 1
    dec ecx
    jmp .left_loop

.pack_result:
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

.overflow_to_inf:
    mov eax, r10d
    shl eax, 31
    or eax, 07F800000h ; infinito
    mov [resultado_i], eax
    jmp .print_result

.underflow_to_zero:
    mov dword [resultado_i], 0
    jmp .print_result

.return_nan:
    mov dword [resultado_i], 07FC00000h ; NaN
    jmp .print_result

.return_a:
    mov eax, [a]
    mov [resultado_i], eax
    jmp .print_result

.return_b:
    mov eax, [b]
    mov [resultado_i], eax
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
