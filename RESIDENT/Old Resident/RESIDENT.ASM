locals @@

.model tiny
.code
org 100h

;--------------------------------
; Определение констант
;--------------------------------
L equ 34d         ; левая граница окна
R equ 46d         ; правая граница окна
T equ 5d         ; верхняя граница окна
B equ 19d         ; нижняя граница окна

ATTR equ 03Fh     ; атрибут

HOR_S equ 0C4h    ; символ горизонтальной линии
VERT_S equ 0B3h   ; символ вертикальной линии
TL_CORNER_S equ 0DAh ; верхний левый угол
TR_CORNER_S equ 0BFh ; верхний правый угол
BL_CORNER_S equ 0C0h ; нижний левый угол
BR_CORNER_S equ 0D9h ; нижний правый угол

Start:
		mov ax, 3509h
		int 21h
		mov word ptr Old09, bx
		mov word ptr Old09 + 2, es

		mov bx, 4 * 09h
		push 0
		pop es

		cli

		mov es:[bx], offset NE_New09
		mov ax, cs
		mov es:[bx+2], ax

		sti

		mov ax, 3100h
		mov dx, offset EOP
		shr dx, 4
		inc  dx
		int 21h

;-------------------------------
; Наш обработчик прерывания клавиатуры
;-------------------------------
NE_New09	proc

        mov cs:[saved_ax], ax
        mov cs:[saved_bx], bx
        mov cs:[saved_cx], cx
        mov cs:[saved_dx], dx
        mov cs:[saved_si], si
        mov cs:[saved_di], di
        mov cs:[saved_bp], bp
        mov cs:[saved_sp], sp
        mov cs:[saved_ds], ds
        mov cs:[saved_es], es
        mov cs:[saved_ss], ss ; еще cs и ip
        ; ---- сохранение IP и CS
        push bp
        mov bp, sp
        mov ax, [bp+2]          ; IP
        mov cs:[saved_ip], ax
        mov ax, [bp+4]          ; CS
        mov cs:[saved_cs], ax
        pop bp

        cld
		push ax
        push ds

        push cs
        pop ds

		in al, 60h

		cmp al, 1Eh ; проверка нажатия клавиши 'A'
		jne @@not_A
	    call draw_regs
        jmp @@done

@@not_A:
		cmp al, 1Fh ; проверка нажатия клавиши 'S'
		jne @@done
		call restore_video ; fix if first pressed s

@@done:
; 		in al, 61h
; 		or al, 80h
; 		out 61h, al
; 		and al, not 80h
; 		out 61h, al
;
; 		mov al, 20h
; 		out 20h, al
; 		Это все делает обработчик старого прерывания, так что не нужно его повторять
        pop ds
		pop ax


		db 0EAh         ; код JMP FAR
		Old09 dw 0, 0	; адрес старого обработчика

NE_New09 endp


;-------------------------------------------------------------------------------------------------------------------------------------------------------


;--------------------------------
; Процедура вывода регистров в окне
;--------------------------------
draw_regs proc

    call save_video      ; сохранить видеопамять до нашего окна
    ;call clear_screen    ; очистить экран
    call draw_window     ; нарисовать окно

    call fill_registers

    push ds
    push offset input_buffer
    call print_str       ; вывести сообщение в окне

    ret
draw_regs endp

;--------------------------------
; Процедура сохранения видеопамяти до нашего окна
;--------------------------------
save_video proc

    push ds
    push es
    push si
    push di
    push cx

    push ds
    pop es                  ; es = сегмент данных (буфер)
    push 0b800h
    pop ds                  ; ds = видеопамять

    xor si, si              ; ds:si = видеопамять:0
    mov di, offset video_buffer
    mov cx, 4000

    rep movsb               ; копируем из видеопамяти в буфер

    pop cx
    pop di
    pop si
    pop es
    pop ds

    ret
save_video endp

;--------------------------------
; Процедура восстановления видеопамяти перед выходом
;--------------------------------
restore_video proc

    push ds
    push es
    push si
    push di
    push cx

    push 0b800h
    pop es                  ; es = видеопамять

    mov si, offset video_buffer
    xor di, di
    mov cx, 4000
    cld
    rep movsb               ; копируем из буфера в видеопамять

    pop cx
    pop di
    pop si
    pop es
    pop ds

    ret
restore_video endp

;--------------------------------
; Процедура рисования окна
;--------------------------------
draw_window proc
    push es
    push di
    push ax
    push cx
    push dx
    push bx

    mov ax, 0B800h
    mov es, ax

    ; верхний ряд окна
    mov di, (T * 80 + L) * 2
    mov ah, ATTR
    mov al, TL_CORNER_S ; левый верхний угол
    stosw

    mov cx, R - L - 1   ; длина верхней линии
    mov al, HOR_S
    rep stosw

    mov al, TR_CORNER_S ; правый верхний угол
    stosw

    ; нижний ряд окна
    mov di, (B * 80 + L) * 2
    mov al, BL_CORNER_S ; левый нижний угол
    stosw

    mov cx, R - L - 1
    mov al, HOR_S
    rep stosw

    mov al, BR_CORNER_S ; правый нижний угол
    stosw

    ; вертикальные линии
    mov cx, B - T - 1
    mov di, ((T + 1) * 80 + L) * 2
    mov al, VERT_S
@@vert_left:
    stosw
    add di, (80 - 1) * 2
    loop @@vert_left

    mov cx, B - T - 1
    mov di, ((T + 1) * 80 + R) * 2
    mov al, VERT_S
@@vert_right:
    stosw
    add di, (80 - 1) * 2
    loop @@vert_right

    ; заполнение окна пробелами
    mov ah, ATTR
    mov al, 20h
    mov dx, B - T - 1
    mov cx, R - L - 1
    mov di, ((T + 1) * 80 + (L + 1)) * 2
@@fill_loop:
    push cx
    rep stosw
    pop cx
    add di, (80 - (R - L - 1)) * 2
    dec dx
    cmp dx, 0h
    jne @@fill_loop

    pop bx
    pop dx
    pop cx
    pop ax
    pop di
    pop es
    ret
draw_window endp

;--------------------------------
; Процедура вывода строки в окне
;--------------------------------
print_str proc
    push bp
    mov bp, sp

    push si
    push di
    push ds
    push es
    push ax
    push bx
    push cx

    mov ax, 0b800h
    mov es, ax
    mov di, ((T + 1) * 80 + L + 1) * 2 ; координаты начала текста

    ; загрузка адреса строки
    mov si, [bp+4]
    mov ax, [bp+6]
    mov ds, ax

    xor bx, bx ; счетчик символов в строке
    xor cx, cx ; счетчик строк

@@print_loop:
    lodsb        ; загрузить следующий символ в AL
    cmp al, 23h  ; '#' символ новой строки
    je @@new_line
    cmp bx, R - L - 1
    je @@new_line_and_print
    jmp @@no_new_line

@@new_line_and_print:
    dec si
    jmp @@new_line

@@new_line:
    cmp cx, (B - T - 2)
    je @@done      ; проверка на переполнение текста
    inc cx
    push cx
    push ax

    mov di, ((T + 1) * 80 + L + 1) * 2
    mov ax, cx
    shl cx, 7
    shl ax, 5
    add cx, ax
    add di, cx

    pop ax
    pop cx
    xor bx, bx
    jmp @@print_loop

@@no_new_line:
    cmp al, 24h ; '$' конец строки
    je @@done
    mov ah, ATTR
    stosw
    inc bx
    jmp @@print_loop

@@done:
    pop cx
    pop bx
    pop ax
    pop es
    pop ds
    pop di
    pop si
    pop bp
    ret 4
print_str endp


;--------------------------------
; Процедура преобразования слова в 4-значный шестнадцатеричный код
;--------------------------------
; AX = число
; ES:DI = куда писать 4 символа
word_to_hex proc
    push ax
    push bx
    push cx
    push dx

    mov cx, 4

@@loop:
    rol ax, 4
    mov bl, al
    and bl, 0Fh
    cmp bl, 9
    jbe @@digit
    add bl, 7
@@digit:
    add bl, '0'
    mov es:[di], bl
    inc di
    loop @@loop

    pop dx
    pop cx
    pop bx
    pop ax
    ret
word_to_hex endp

;--------------------------------
; Процедура подставляющая значения регистров в input_buffer
;--------------------------------
fill_registers proc

    push es
    push di

    push cs
    pop es

    ; AX
    mov ax, saved_ax
    mov di, offset input_buffer + 6
    call word_to_hex

    ; BX
    mov ax, saved_bx
    mov di, offset input_buffer + 16
    call word_to_hex

    ; CX
    mov ax, saved_cx
    mov di, offset input_buffer + 26
    call word_to_hex

    ; DX
    mov ax, saved_dx
    mov di, offset input_buffer + 36
    call word_to_hex

    ; SI
    mov ax, saved_si
    mov di, offset input_buffer + 46
    call word_to_hex

    ; DI
    mov ax, saved_di
    mov di, offset input_buffer + 56
    call word_to_hex

    ; BP
    mov ax, saved_bp
    mov di, offset input_buffer + 66
    call word_to_hex

    ; SP
    mov ax, saved_sp
    mov di, offset input_buffer + 76
    call word_to_hex

    ; DS
    mov ax, saved_ds
    mov di, offset input_buffer + 86
    call word_to_hex

    ; ES
    mov ax, saved_es
    mov di, offset input_buffer + 96
    call word_to_hex

    ; SS
    mov ax, saved_ss
    mov di, offset input_buffer + 106
    call word_to_hex

    ; CS
    mov ax, saved_cs
    mov di, offset input_buffer + 116
    call word_to_hex

    ; IP
    mov ax, saved_ip
    mov di, offset input_buffer + 126
    call word_to_hex

    pop di
    pop es
    ret
fill_registers endp

;--------------------------------
; Сообщение для вывода
;--------------------------------
input_buffer  db " AX = 0000# BX = 0000# CX = 0000# DX = 0000# SI = 0000# DI = 0000# BP = 0000# SP = 0000# DS = 0000# ES = 0000# SS = 0000# CS = 0000# IP = 0000#$"

;--------------------------------
; Буфер для сохранения видеопамяти до нашего окна
;--------------------------------
video_buffer db (4000d) dup(0)

;--------------------------------
; Переменные регистров
;--------------------------------
saved_ax dw 0
saved_bx dw 0
saved_cx dw 0
saved_dx dw 0
saved_si dw 0
saved_di dw 0
saved_bp dw 0
saved_sp dw 0
saved_ds dw 0
saved_es dw 0
saved_ss dw 0
saved_cs dw 0
saved_ip dw 0

EOP:
end Start
