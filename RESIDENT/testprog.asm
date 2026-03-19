.model tiny
.code
org 100h

start:

    ; DS = CS (источник копирования)
    push cs
    pop ds

    ; ES = 5555
    mov ax,5555h
    mov es,ax

    mov si,100h
    xor di,di

    mov cx,program_end - start
    cld
    rep movsb

    ; FAR переход в новый сегмент
    push 5555h
    push offset relocated_start
    retf


;--------------------------------
; Код после перемещения
;--------------------------------

relocated_start:

    mov ax,1111h
    mov bx,2222h
    mov cx,3333h
    mov dx,4444h
    mov si,5555h
    mov di,6666h
    mov bp,7777h

    mov ax,8888h
    mov ds,ax

    mov ax,9999h
    mov es,ax

    cli
    mov ax,0AAAh
    mov ss,ax
    mov sp,0FFF0h
    sti

wait_key:

    mov ah,00h
    int 16h

    jmp wait_key

program_end:

end start
