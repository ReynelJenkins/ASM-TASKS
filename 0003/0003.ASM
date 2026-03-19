.model tiny 
.code

org 100h

Start:
	mov ax, 0b800h

	mov es, ax ; pochemy
	xor bx, bx ; bx = 0 Default all registers = 0 (.com standart)

	mov byte ptr es:[(bx + 24 * 160 + 80)], 0A1h
	mov byte ptr es:[(bx + 24 * 160 + 80 + 1)], (4eh or 80h) ; (4eh + 80h = ceh - blinking attribute)

	;mov es:byte ptr [bx], 03h
	;mov es:byte ptr [bx], 4eh

	;mov word ptr es:[bx], 4e03h
	
	mov ax, 4C00h
	int 21h

end Start