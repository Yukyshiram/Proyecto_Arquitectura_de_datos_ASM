default rel

section .text
    global sumar_fp
    global restar_fp
    global multiplicar_fp
    global dividir_fp

; ------------------------------------------------------------
; float sumar_fp(float a, float b)
; Implementacion basica IEEE 754 (precision simple)
; ------------------------------------------------------------
sumar_fp:
    push rbx

    movd eax, xmm0 ; a bits
    movd ebx, xmm1 ; b bits

    ; Revisar si A es NaN o infinito
    mov ecx, eax
    shr ecx, 23
    and ecx, 0FFh

    mov edx, eax
    and edx, 07FFFFFh

    cmp ecx, 255
    jne .sum_check_b_special

    cmp edx, 0
    jne .sum_return_nan
    jmp .sum_a_is_inf

.sum_check_b_special:
    ; Revisar si B es NaN o infinito
    mov ecx, ebx
    shr ecx, 23
    and ecx, 0FFh

    mov edx, ebx
    and edx, 07FFFFFh

    cmp ecx, 255
    jne .sum_check_zeros

    cmp edx, 0
    jne .sum_return_nan
    jmp .sum_b_is_inf

.sum_check_zeros:
    ; A es cero
    mov ecx, eax
    and ecx, 07FFFFFFFh
    cmp ecx, 0
    je .sum_return_b

    ; B es cero
    mov ecx, ebx
    and ecx, 07FFFFFFFh
    cmp ecx, 0
    je .sum_return_a

    jmp .sum_normal

.sum_a_is_inf:
    mov ecx, ebx
    shr ecx, 23
    and ecx, 0FFh

    mov edx, ebx
    and edx, 07FFFFFh

    cmp ecx, 255
    jne .sum_return_a

    cmp edx, 0
    jne .sum_return_nan

    mov ecx, eax
    shr ecx, 31
    mov edx, ebx
    shr edx, 31

    cmp ecx, edx
    jne .sum_return_nan

    jmp .sum_return_a

.sum_b_is_inf:
    jmp .sum_return_b

.sum_normal:
    movd eax, xmm0
    movd ebx, xmm1

    mov r8d, eax
    shr r8d, 31
    and r8d, 1

    mov r9d, ebx
    shr r9d, 31
    and r9d, 1

    mov ecx, eax
    shr ecx, 23
    and ecx, 0FFh

    mov edx, ebx
    shr edx, 23
    and edx, 0FFh

    mov esi, eax
    and esi, 07FFFFFh

    mov edi, ebx
    and edi, 07FFFFFh

    cmp ecx, 0
    je .sum_skip_hidden_a
    or esi, 0800000h
.sum_skip_hidden_a:

    cmp edx, 0
    je .sum_skip_hidden_b
    or edi, 0800000h
.sum_skip_hidden_b:

.sum_align_loop:
    cmp ecx, edx
    je .sum_aligned

    ja .sum_a_exp_bigger

    shr esi, 1
    inc ecx
    jmp .sum_align_loop

.sum_a_exp_bigger:
    shr edi, 1
    inc edx
    jmp .sum_align_loop

.sum_aligned:
    cmp r8d, r9d
    je .sum_same_sign

    cmp esi, edi
    jae .sum_a_ge_b

    sub edi, esi
    mov esi, edi
    mov r10d, r9d
    jmp .sum_normalize_after_sub

.sum_a_ge_b:
    sub esi, edi
    mov r10d, r8d
    jmp .sum_normalize_after_sub

.sum_same_sign:
    add esi, edi
    mov r10d, r8d

    cmp esi, 01000000h
    jb .sum_pack_result

    shr esi, 1
    inc ecx
    jmp .sum_pack_result

.sum_normalize_after_sub:
    cmp esi, 0
    jne .sum_left_normalize

    xor eax, eax
    jmp .sum_finish_bits

.sum_left_normalize:
.sum_left_loop:
    cmp ecx, 0
    je .sum_underflow_to_zero

    cmp esi, 0800000h
    jae .sum_pack_result

    shl esi, 1
    dec ecx
    jmp .sum_left_loop

.sum_pack_result:
    cmp ecx, 255
    jae .sum_overflow_to_inf

    cmp ecx, 0
    jle .sum_underflow_to_zero

    and esi, 07FFFFFh

    mov eax, r10d
    shl eax, 31

    shl ecx, 23
    or eax, ecx
    or eax, esi
    jmp .sum_finish_bits

.sum_overflow_to_inf:
    mov eax, r10d
    shl eax, 31
    or eax, 07F800000h
    jmp .sum_finish_bits

.sum_underflow_to_zero:
    xor eax, eax
    jmp .sum_finish_bits

.sum_return_nan:
    mov eax, 07FC00000h
    jmp .sum_finish_bits

.sum_return_a:
    movd eax, xmm0
    jmp .sum_finish_bits

.sum_return_b:
    movd eax, xmm1

.sum_finish_bits:
    movd xmm0, eax
    pop rbx
    ret

; ------------------------------------------------------------
; float restar_fp(float a, float b)
; a - b = a + (-b)
; ------------------------------------------------------------
restar_fp:
    movd ebx, xmm1
    xor ebx, 080000000h
    movd xmm1, ebx
    jmp sumar_fp

; ------------------------------------------------------------
; float multiplicar_fp(float a, float b)
; Implementacion basica IEEE 754 (precision simple)
; ------------------------------------------------------------
multiplicar_fp:
    push rbx

    movd eax, xmm0
    movd ebx, xmm1

    ; exp_a en ecx, frac_a en edx
    mov ecx, eax
    shr ecx, 23
    and ecx, 0FFh

    mov edx, eax
    and edx, 07FFFFFh

    ; exp_b en esi, frac_b en edi
    mov esi, ebx
    shr esi, 23
    and esi, 0FFh

    mov edi, ebx
    and edi, 07FFFFFh

    ; NaN en A
    cmp ecx, 255
    jne .mul_check_b_nan_inf
    cmp edx, 0
    jne .mul_return_nan

.mul_check_b_nan_inf:
    ; NaN en B
    cmp esi, 255
    jne .mul_check_inf_zero_combo
    cmp edi, 0
    jne .mul_return_nan

.mul_check_inf_zero_combo:
    ; Clasificacion rapida:
    ; r8d = A es infinito
    ; r9d = B es infinito
    ; r10d = A es cero
    ; r11d = B es cero
    mov r8d, 0
    cmp ecx, 255
    jne .mul_a_not_inf
    cmp edx, 0
    jne .mul_a_not_inf
    mov r8d, 1
.mul_a_not_inf:

    mov r9d, 0
    cmp esi, 255
    jne .mul_b_not_inf
    cmp edi, 0
    jne .mul_b_not_inf
    mov r9d, 1
.mul_b_not_inf:

    mov r10d, 0
    mov edx, eax
    and edx, 07FFFFFFFh
    cmp edx, 0
    jne .mul_a_not_zero
    mov r10d, 1
.mul_a_not_zero:

    mov r11d, 0
    mov edx, ebx
    and edx, 07FFFFFFFh
    cmp edx, 0
    jne .mul_b_not_zero
    mov r11d, 1
.mul_b_not_zero:

    cmp r8d, 1
    jne .mul_check_binf_azero
    cmp r11d, 1
    je .mul_return_nan

.mul_check_binf_azero:
    cmp r9d, 1
    jne .mul_check_inf_return
    cmp r10d, 1
    je .mul_return_nan

.mul_check_inf_return:
    cmp r8d, 1
    je .mul_return_inf_xor
    cmp r9d, 1
    je .mul_return_inf_xor

    cmp r10d, 1
    je .mul_return_zero
    cmp r11d, 1
    je .mul_return_zero

    ; Caso normal
    movd eax, xmm0
    movd ebx, xmm1

    mov r8d, eax
    shr r8d, 31
    and r8d, 1

    mov r9d, ebx
    shr r9d, 31
    and r9d, 1

    mov r10d, r8d
    xor r10d, r9d

    mov ecx, eax
    shr ecx, 23
    and ecx, 0FFh

    mov edx, ebx
    shr edx, 23
    and edx, 0FFh

    mov esi, eax
    and esi, 07FFFFFh

    mov edi, ebx
    and edi, 07FFFFFh

    or esi, 0800000h
    or edi, 0800000h

    add ecx, edx
    sub ecx, 127

    mov eax, esi
    mul edi

    test edx, 08000h
    jnz .mul_normalize_high

    mov esi, edx
    shl esi, 9
    mov edi, eax
    shr edi, 23
    or esi, edi
    jmp .mul_pack

.mul_normalize_high:
    inc ecx
    mov esi, edx
    shl esi, 8
    mov edi, eax
    shr edi, 24
    or esi, edi

.mul_pack:
    cmp ecx, 255
    jae .mul_overflow_to_inf

    cmp ecx, 0
    jle .mul_underflow_to_zero

    and esi, 07FFFFFh

    mov eax, r10d
    shl eax, 31

    shl ecx, 23
    or eax, ecx
    or eax, esi
    jmp .mul_finish_bits

.mul_return_inf_xor:
    movd eax, xmm0
    shr eax, 31
    and eax, 1
    movd ebx, xmm1
    shr ebx, 31
    and ebx, 1
    xor eax, ebx
    shl eax, 31
    or eax, 07F800000h
    jmp .mul_finish_bits

.mul_return_zero:
    movd eax, xmm0
    shr eax, 31
    and eax, 1
    movd ebx, xmm1
    shr ebx, 31
    and ebx, 1
    xor eax, ebx
    shl eax, 31
    jmp .mul_finish_bits

.mul_overflow_to_inf:
    mov eax, r10d
    shl eax, 31
    or eax, 07F800000h
    jmp .mul_finish_bits

.mul_underflow_to_zero:
    mov eax, r10d
    shl eax, 31
    jmp .mul_finish_bits

.mul_return_nan:
    mov eax, 07FC00000h

.mul_finish_bits:
    movd xmm0, eax
    pop rbx
    ret

; ------------------------------------------------------------
; float dividir_fp(float a, float b)
; Implementacion basica IEEE 754 (precision simple)
; ------------------------------------------------------------
dividir_fp:
    push rbx

    movd eax, xmm0
    movd ebx, xmm1

    ; exp_a en ecx, frac_a en edx
    mov ecx, eax
    shr ecx, 23
    and ecx, 0FFh

    mov edx, eax
    and edx, 07FFFFFh

    ; exp_b en esi, frac_b en edi
    mov esi, ebx
    shr esi, 23
    and esi, 0FFh

    mov edi, ebx
    and edi, 07FFFFFh

    cmp ecx, 255
    jne .div_check_b_nan
    cmp edx, 0
    jne .div_return_nan

.div_check_b_nan:
    cmp esi, 255
    jne .div_classify_inf_zero
    cmp edi, 0
    jne .div_return_nan

.div_classify_inf_zero:
    xor r8d, r8d
    xor r9d, r9d
    xor r10d, r10d
    xor r11d, r11d

    cmp ecx, 255
    jne .div_check_b_inf
    cmp edx, 0
    jne .div_check_b_inf
    mov r8d, 1

.div_check_b_inf:
    cmp esi, 255
    jne .div_check_a_zero
    cmp edi, 0
    jne .div_check_a_zero
    mov r9d, 1

.div_check_a_zero:
    mov edx, eax
    and edx, 07FFFFFFFh
    cmp edx, 0
    jne .div_check_b_zero
    mov r10d, 1

.div_check_b_zero:
    mov edx, ebx
    and edx, 07FFFFFFFh
    cmp edx, 0
    jne .div_special_cases
    mov r11d, 1

.div_special_cases:
    cmp r8d, 1
    jne .div_check_0_div_0
    cmp r9d, 1
    je .div_return_nan

.div_check_0_div_0:
    cmp r10d, 1
    jne .div_check_x_div_0
    cmp r11d, 1
    je .div_return_nan

.div_check_x_div_0:
    cmp r11d, 1
    jne .div_check_0_div_x
    jmp .div_return_inf_xor

.div_check_0_div_x:
    cmp r10d, 1
    jne .div_check_inf_div_x
    jmp .div_return_zero_xor

.div_check_inf_div_x:
    cmp r8d, 1
    jne .div_check_x_div_inf
    jmp .div_return_inf_xor

.div_check_x_div_inf:
    cmp r9d, 1
    jne .div_normal
    jmp .div_return_zero_xor

.div_normal:
    movd eax, xmm0
    movd ebx, xmm1

    mov r8d, eax
    shr r8d, 31
    and r8d, 1

    mov r9d, ebx
    shr r9d, 31
    and r9d, 1

    mov r10d, r8d
    xor r10d, r9d

    mov ecx, eax
    shr ecx, 23
    and ecx, 0FFh

    mov edx, ebx
    shr edx, 23
    and edx, 0FFh

    mov esi, eax
    and esi, 07FFFFFh

    mov edi, ebx
    and edi, 07FFFFFh

    or esi, 0800000h
    or edi, 0800000h

    sub ecx, edx
    add ecx, 127

    mov eax, esi
    xor edx, edx
    shld edx, eax, 23
    shl eax, 23

    div edi
    mov esi, eax

    cmp esi, 0
    je .div_underflow_to_zero

.div_left_normalize:
    cmp esi, 0800000h
    jae .div_check_right_normalize
    shl esi, 1
    dec ecx
    jmp .div_left_normalize

.div_check_right_normalize:
    cmp esi, 01000000h
    jb .div_pack
    shr esi, 1
    inc ecx
    jmp .div_check_right_normalize

.div_pack:
    cmp ecx, 255
    jae .div_overflow_to_inf

    cmp ecx, 0
    jle .div_underflow_to_zero

    and esi, 07FFFFFh

    mov eax, r10d
    shl eax, 31

    shl ecx, 23
    or eax, ecx
    or eax, esi
    jmp .div_finish_bits

.div_return_inf_xor:
    movd eax, xmm0
    shr eax, 31
    and eax, 1
    movd ebx, xmm1
    shr ebx, 31
    and ebx, 1
    xor eax, ebx
    shl eax, 31
    or eax, 07F800000h
    jmp .div_finish_bits

.div_return_zero_xor:
    movd eax, xmm0
    shr eax, 31
    and eax, 1
    movd ebx, xmm1
    shr ebx, 31
    and ebx, 1
    xor eax, ebx
    shl eax, 31
    jmp .div_finish_bits

.div_overflow_to_inf:
    mov eax, r10d
    shl eax, 31
    or eax, 07F800000h
    jmp .div_finish_bits

.div_underflow_to_zero:
    mov eax, r10d
    shl eax, 31
    jmp .div_finish_bits

.div_return_nan:
    mov eax, 07FC00000h

.div_finish_bits:
    movd xmm0, eax
    pop rbx
    ret

section .note.GNU-stack noalloc noexec nowrite progbits
