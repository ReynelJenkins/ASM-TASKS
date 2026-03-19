locals @@

.model tiny
.code
org 100h

;--------------------------------
; Определение констант
;--------------------------------
L equ 34
R equ 46
T equ 5
B equ 19

ATTR equ 03Fh

HOR_S equ 0C4h
VERT_S equ 0B3h
TL_CORNER_S equ 0DAh
TR_CORNER_S equ 0BFh
BL_CORNER_S equ 0C0h
BR_CORNER_S equ 0D9h

Start:

        mov ax,3509h
        int 21h
        mov word ptr Old09,bx
        mov word ptr Old09+2,es

        mov bx,4*09h
        xor ax,ax
        mov es,ax

        cli
        mov es:[bx],offset NE_New09
        mov ax,cs
        mov es:[bx+2],ax
        sti

        mov ax,3100h
        mov dx,offset EOP
        shr dx,4
        inc dx
        int 21h


;-------------------------------------------------
; Обработчик клавиатуры
;-------------------------------------------------
NE_New09 proc

        ; сохранение регистров программы
        mov cs:[saved_ax],ax
        mov cs:[saved_bx],bx
        mov cs:[saved_cx],cx
        mov cs:[saved_dx],dx
        mov cs:[saved_si],si
        mov cs:[saved_di],di
        mov cs:[saved_bp],bp
        mov cs:[saved_sp],sp
        mov cs:[saved_ds],ds
        mov cs:[saved_es],es
        mov cs:[saved_ss],ss

        ; сохранение IP и CS
        push bp
        push dx

        mov bp,sp
        mov dx,[bp+2]
        mov cs:[saved_ip],dx
        mov dx,[bp+4]
        mov cs:[saved_cs],dx

        pop dx
        pop bp

        push ax
        push ds

        push cs
        pop ds

        in al,60h

        cmp al,43h ; Проверка нажатия клавши F9
        jne @@not_A
        call draw_regs
        jmp @@done

@@not_A:

        cmp al,44h ; Проверка нажатия клавиши F10
        jne @@done
        call restore_video

@@done:

        pop ds
        pop ax

        db 0EAh
Old09   dw 0,0

NE_New09 endp


;-------------------------------------------------
; Вывод окна регистров
;-------------------------------------------------
draw_regs proc

        cmp cs:video_saved,1
        je @@skip_save

        call save_video
        mov cs:video_saved,1

@@skip_save:

        call draw_window
        call fill_registers

        push ds
        push offset input_buffer
        call print_str

        ret
draw_regs endp


;-------------------------------------------------
; Сохранение видеопамяти
;-------------------------------------------------
save_video proc

        push ds
        push es
        push si
        push di
        push cx

        push cs
        pop es

        mov ax,0B800h
        mov ds,ax

        xor si,si
        mov di,offset video_buffer
        mov cx,4000

        cld
        rep movsb

        pop cx
        pop di
        pop si
        pop es
        pop ds

        ret
save_video endp


;-------------------------------------------------
; Восстановление видеопамяти
;-------------------------------------------------
restore_video proc

        cmp cs:video_saved,0
        je @@exit

        push ds
        push es
        push si
        push di
        push cx

        mov ax,0B800h
        mov es,ax

        push cs
        pop ds

        mov si,offset video_buffer
        xor di,di
        mov cx,4000

        cld
        rep movsb

        mov cs:video_saved,0

        pop cx
        pop di
        pop si
        pop es
        pop ds

@@exit:
        ret
restore_video endp


;-------------------------------------------------
; Рисование окна
;-------------------------------------------------
draw_window proc

        push es
        push di
        push ax
        push cx
        push dx
        push bx

        mov ax,0B800h
        mov es,ax

        mov di,(T*80+L)*2
        mov ah,ATTR
        mov al,TL_CORNER_S
        stosw

        mov cx,R-L-1
        mov al,HOR_S
        rep stosw

        mov al,TR_CORNER_S
        stosw

        mov di,(B*80+L)*2
        mov al,BL_CORNER_S
        stosw

        mov cx,R-L-1
        mov al,HOR_S
        rep stosw

        mov al,BR_CORNER_S
        stosw

        mov cx,B-T-1
        mov di,((T+1)*80+L)*2
        mov al,VERT_S

@@vert_left:
        stosw
        add di,(80-1)*2
        loop @@vert_left

        mov cx,B-T-1
        mov di,((T+1)*80+R)*2
        mov al,VERT_S

@@vert_right:
        stosw
        add di,(80-1)*2
        loop @@vert_right

        mov ah,ATTR
        mov al,20h
        mov dx,B-T-1
        mov cx,R-L-1
        mov di,((T+1)*80+(L+1))*2

@@fill:
        push cx
        rep stosw
        pop cx
        add di,(80-(R-L-1))*2
        dec dx
        jne @@fill

        pop bx
        pop dx
        pop cx
        pop ax
        pop di
        pop es
        ret

draw_window endp


;-------------------------------------------------
; Вывод строки
;-------------------------------------------------
print_str proc
    push bp
    mov bp,sp

    push si
    push di
    push ds
    push es
    push ax
    push bx
    push cx
    push dx

    mov ax,0B800h
    mov es,ax
    mov di,((T+1)*80+L+1)*2

    mov si,[bp+4]
    mov ax,[bp+6]
    mov ds,ax

    xor bx,bx
    xor cx,cx

@@print_loop:

    lodsb

    cmp al,'#'
    je @@newline

    cmp bx,R-L-1
    je @@newline2

    jmp @@char

@@newline2:
    dec si

@@newline:

    cmp cx,B-T-2
    je @@done

    inc cx

    mov di,((T+1)*80+L+1)*2

    mov dx,cx
    mov ax,dx
    shl dx,7
    shl ax,5
    add dx,ax
    add di,dx

    xor bx,bx
    jmp @@print_loop

@@char:

    cmp al,'$'
    je @@done

    mov ah,ATTR
    stosw
    inc bx
    jmp @@print_loop

@@done:

    pop dx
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


;-------------------------------------------------
; Процедура перевода слова в хекс
;-------------------------------------------------
word_to_hex proc

        push ax
        push bx
        push cx

        mov cx,4

@@loop:

        rol ax,4
        mov bl,al
        and bl,0Fh

        cmp bl,9
        jbe @@digit
        add bl,7 ; в 866 кодировке буквы латинского алфавита идут через 7 символов после цифр

@@digit:
        add bl,'0'
        mov es:[di],bl
        inc di
        loop @@loop

        pop cx
        pop bx
        pop ax
        ret

word_to_hex endp


;-------------------------------------------------
; Заполнение строки регистрами
;-------------------------------------------------
fill_registers proc

        push es
        push di

        push cs
        pop es

        mov ax,saved_ax
        mov di,offset input_buffer+6
        call word_to_hex

        mov ax,saved_bx
        mov di,offset input_buffer+17
        call word_to_hex

        mov ax,saved_cx
        mov di,offset input_buffer+28
        call word_to_hex

        mov ax,saved_dx
        mov di,offset input_buffer+39
        call word_to_hex

        mov ax,saved_si
        mov di,offset input_buffer+50
        call word_to_hex

        mov ax,saved_di
        mov di,offset input_buffer+61
        call word_to_hex

        mov ax,saved_bp
        mov di,offset input_buffer+72
        call word_to_hex

        mov ax,saved_sp
        mov di,offset input_buffer+83
        call word_to_hex

        mov ax,saved_ds
        mov di,offset input_buffer+94
        call word_to_hex

        mov ax,saved_es
        mov di,offset input_buffer+105
        call word_to_hex

        mov ax,saved_ss
        mov di,offset input_buffer+116
        call word_to_hex

        mov ax,saved_cs
        mov di,offset input_buffer+127
        call word_to_hex

        mov ax,saved_ip
        mov di,offset input_buffer+138
        call word_to_hex

        pop di
        pop es
        ret

fill_registers endp


;-------------------------------------------------
; Данные
;-------------------------------------------------

input_buffer db " AX = 0000# BX = 0000# CX = 0000# DX = 0000# SI = 0000# DI = 0000# BP = 0000# SP = 0000# DS = 0000# ES = 0000# SS = 0000# CS = 0000# IP = 0000#$"

video_buffer db 4000 dup(0)

video_saved db 0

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
