.model tiny
.code
org 100h				; PC = 256;

Start:		mov ah, 09h		; AH = 9; DOS Fn 09h - puts(DX);
		mov dx, offset Hello	; DX = &Hello;
		int 21h			; (*IntrTab;le [0x21]) ();

		mov ax, 4c00h		; SO Fn 4ch - exit(AL) 4c - AH 00 - AL
		int 21h


Hello		db 0dh, 0ah, 'MEOW MEOW PLTRSHK$'

end		Start