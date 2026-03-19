.model tiny
.code
org 100h

;--------------------------------
; Определение констант
;--------------------------------
L equ 20d         ; левая граница окна
R equ 60d         ; правая граница окна
T equ 10d         ; верхняя граница окна
B equ 15d         ; нижняя граница окна

ATTR equ 03Fh     ; атрибут

HOR_S equ 0C4h    ; символ горизонтальной линии
VERT_S equ 0B3h   ; символ вертикальной линии
TL_CORNER_S equ 0DAh ; верхний левый угол
TR_CORNER_S equ 0BFh ; верхний правый угол
BL_CORNER_S equ 0C0h ; нижний левый угол
BR_CORNER_S equ 0D9h ; нижний правый угол

;--------------------------------
; Начало программы
;--------------------------------

start:
    ; установить текстовый режим 80x25
    mov ax, 3
    int 10h

    mov si, 80h        ; PSP: начало командной строки
    mov cl, [si]       ; длина строки
    xor ch, ch         ; обнуление старшего байта
    cmp cl, (R - L - 1) * (B - T - 1)
    jbe ok_len
    mov cl, (R - L - 1) * (B - T - 1)
    ok_len:

    add si, 2          ; перейти к началу строки
    mov di, offset input_buffer  ; куда копируем для DOS
    rep movsb

    ; добавляем '$' в конец строки
    mov al, '$'
    mov [di - 1], al ; -1 тк последний символ CR carriage return

    call save_video      ; сохранить видеопамять до нашего окна
    call clear_screen    ; очистить экран
    call draw_window     ; нарисовать окно

    push ds
    push offset input_buffer
    call print_str       ; вывести сообщение в окне

    ; ожидание нажатия клавиши
    mov ah, 0
    int 16h

    call restore_video    ; восстановить видеопамять перед выходом

    ; завершение программы
    mov ax, 4c00h
    int 21h

;--------------------------------
; Сообщение для вывода
;--------------------------------
input_buffer  db (R - L - 1) * (B - T - 1) dup(0) ; место под символы ? - просто резервирует память - там может лежать мусор (aka malloc)

;--------------------------------
; Буфер для сохранения видеопамяти до нашего окна
;--------------------------------
video_buffer db 80 * 25 * 2 dup(0)

;--------------------------------
; Процедура очистки экрана
;--------------------------------
clear_screen proc
    push es
    push di
    push cx
    push ax

    mov ax, 0B800h   ; сегмент видеопамяти текста
    mov es, ax
    xor di, di       ; начальная позиция в начале экрана
    mov cx, 80 * 25  ; общее количество символов
    mov ax, 0020h    ; символ пробел с атрибутом 0
    rep stosw        ; заполнить экран пробелами

    pop ax
    pop cx
    pop di
    pop es
    ret
clear_screen endp

;--------------------------------
; Процедура сохранения видеопамяти до нашего окна
;--------------------------------
save_video proc
    push es
    push di
    push cx
    push ax

    push ds
    push 0b800h
    pop ds
    pop es

    mov si, 0
    mov cx, 80 * 25 * 2
    mov di, offset video_buffer
    rep movsb           ; скопировать видеопамять окна в буфер es:di из видеопамяти ds:si

    push es
    pop ds

    pop ax
    pop cx
    pop di
    pop es
    ret
save_video endp

;--------------------------------
; Процедура восстановления видеопамяти перед выходом
;--------------------------------
restore_video proc
    push es
    push di
    push cx
    push ax

    push 0b800h
    pop es
    xor di, di

    mov si, offset video_buffer
    mov cx, 80 * 25 * 2
    rep movsb           ; скопировать видеопамять из буфера ds:si обратно в видеопамять es:di

    push es
    pop ds

    pop ax
    pop cx
    pop di
    pop es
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
vert_left:
    stosw
    add di, (80 - 1) * 2
    loop vert_left

    mov cx, B - T - 1
    mov di, ((T + 1) * 80 + R) * 2
    mov al, VERT_S
vert_right:
    stosw
    add di, (80 - 1) * 2
    loop vert_right

    ; заполнение окна пробелами
    mov ah, ATTR
    mov al, 20h
    mov dx, B - T - 1
    mov cx, R - L - 1
    mov di, ((T + 1) * 80 + (L + 1)) * 2
fill_loop:
    push cx
    rep stosw
    pop cx
    add di, (80 - (R - L - 1)) * 2
    dec dx
    cmp dx, 0h
    jne fill_loop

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

print_loop:
    lodsb        ; загрузить следующий символ в AL
    cmp al, 23h  ; '#' символ новой строки
    je new_line
    cmp bx, R - L - 1
    je new_line_and_print
    jmp no_new_line

new_line_and_print:
    dec si
    jmp new_line

new_line:
    cmp cx, (B - T - 2)
    je done      ; проверка на переполнение текста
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
    jmp print_loop

no_new_line:
    cmp al, 24h ; '$' конец строки
    je done
    mov ah, ATTR
    stosw
    inc bx
    jmp print_loop

done:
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
end start
