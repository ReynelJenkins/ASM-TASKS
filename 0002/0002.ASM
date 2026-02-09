.model tiny
.code
org 100h

Start:		

CRLF		equ 0dh, 0ah
EOL		equ '$'

		mov ah, 09h
		mov dx, offset HelloMsg
		int 21h

		mov ah, 08h
		int 21h
		mov ah, 0h

		mov bx, 31h		
		cmp ax, bx
		je f1
		
		mov bx, 32h
		cmp ax, bx
		je f2

		mov bx, 33h
		cmp ax, bx
		je f3
		
		jmp ferr

ferr:
		mov ah, 09h
		mov dx, offset ErrMsg
		int 21h
	
		jmp exit

f1:
		mov ah, 09h
		mov dx, offset Msg1
		int 21h

		jmp exit

f2:
		mov ah, 09h
		mov dx, offset Msg2
		int 21h

		jmp exit

f3:
		mov ah, 09h
		mov dx, offset Msg3
		int 21h

		jmp exit

exit:
		mov ax, 4C00h
		int 21h

HelloMsg 	db CRLF, 'Select number 1/2/3:', CRLF, EOL 
Msg1		db 'You selected 1', EOL
Msg2		db 'You selected 2', EOL
Msg3		db 'You selected 3', EOL
ErrMsg		db 'Invalid character', EOL

end Start