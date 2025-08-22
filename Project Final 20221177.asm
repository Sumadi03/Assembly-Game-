org 100h
WIN_X equ 15
WIN_Y equ 23
WIN_LEN equ 11
HEALTHA_LOCATION equ 15      ;equ means replace so bacially if you see HealthA_location just replace it with 15
HEALTHB_LOCATION equ 55
WALLS_COL equ 40
HOLE_WIDTH equ 3
WALLS_COLOR equ 04h
WALLS_SPEED equ 06
BULLETA_START_X equ 5
BULLETA_START_Y equ 8
BULLETB_START_X equ 73
BULLETB_START_Y equ 18
.data
	healthA db 5
	healthB db 5
	bulletA_location db 0     ;checks if its on the screen or not 
	bulletA_state db 0 ; state 0 mean disappear 1 mean appear 
	bulletB_location db 0
	bulletB_state db 0 ; state 0 mean disappear 1 mean appear 
	wall_location db 0 
	wall_direction db 0 ; 0 mean down 1 mean up 
	wall_spped db WALLS_SPEED
	healthMsg db "HEALTH",0
	playerAMsg db "PlayerA wins",0   ;regular strings to print on the screen 
	playerBMsg db "PlayerB wins",0 

.code    

main proc
	; set video mode    
	mov ax, 3     ; text mode 80colsx25rows, 16 colors, 8 pages (ah=0, al=3)
	int 10h       ; to set video mode 
	
	; cancel blinking and enable all 16 colors:
	mov ax, 1003h    
	mov bx, 0
	int 10h
	
	mov ax,@data
	mov ds,ax  
	         
	          

game_again:
	call drawGame ;clears the screen and draws the players and 
game_loop:
	; CX:DX microsecond 
	; cx:dx 1.5 ms = 150000 = 249f0h
	mov cx,2h
	mov dx,049f0h  ;line 46 and 47 specify the time in microseconds to wait 
	mov ah,86h ; wait 
	int 15h             ;got this idea from stack overflow and it specifys how long each loop is and is basically a timer that to control how long the game takes to update  
	call gameUpdate
	;al holds a game status update
	cmp al,0    
	je game_loop ;jump to gameloop if neither player has won 
	cmp al,1
	je gamePlayerA ;jump to gamePlayerA if player 1 has won and displays message that player 1 has won and the game ends 
	cmp al,2
	je gamePlayerB ; jump to gamePlayerB is player 2 has won and diplays message that player 2 has won adn the game ends  
	
	ret      ;if it's none of the above the game just returns 
gamePlayerA:
	; print PlayerA won
	lea dx,playerAMsg    ;points dx to playerAMsg
	mov ah,WIN_Y
	mov al,WIN_X
	mov cx,2fh
	call printString
	jmp game_wait
gamePlayerB:
	; print PlayerB won 
	lea dx,playerBMsg  ;points dx to playerBMsg 
	mov ah,WIN_Y
	mov al,WIN_X
	mov cx,2fh
	call printString
game_wait:
	; CX:DX microsecond 
	; cx:dx 3s = 3000000 = 2dc6c0h
	mov cx,2dh
	mov dx,0c6c0h
	mov ah,86h ; wait 
	int 15h
	call ClearWinBullet
	jmp game_again
main endp
 


gameUpdate proc
	; check if there are key pressed 
	mov ah,1
	int 16h
	jz gameUpdateU ;if the ZF(zero flag)=0 then no key is pressed, and it jumps to gameUpdateU
	; remove the char 
	;if the key was pressed and the al is a then the bullet from player 1 is fired and goes to gameUpdateA and if b is pressed the bullet from player 2 is fired the goes to gameUpdateB  
	mov ah,0  
	int 16h
	cmp al,'a' 
	je gameUpdateA
	cmp al,'b' 
	je gameUpdateB
	; we skip other keys 
	jmp gameUpdateDone ;if no key is pressed 
gameUpdateA:
	; player 1 fire
	; we need to check if fire or not 
	cmp bulletA_state,0  ;if the bullet is active 
	jne gameUpdateU ; already fire 
	mov bulletA_state,1 ; fire
	mov bulletA_location,BULLETA_START_X
	jmp gameUpdateU
gameUpdateB:
	; player 2 fire
	; we need to check if fire or not 
	cmp bulletB_state,0
	jne gameUpdateU ; already fire 
	mov bulletB_state,1 ; fire
	mov bulletB_location,BULLETB_START_X 
	
gameUpdateU:  ;checks if the bullet from player 1 is active  
	cmp bulletA_state,0
	je gameUpdateU2 ;if zero jump to gameUpdateU2 which means bullet from player 1 is inactive 
	call bulletAUpdate  ;otherwise it it updates the bullet from player 1
	
gameUpdateU2:     ;checks if the bullet from player 2 is active
	cmp bulletB_state,0
	je gameUpdateUW
	call bulletBUpdate   
	
gameUpdateUW: ;updates the wall speed 
	dec wall_spped       ;dec wall speed by 1 
	jne gampeUpdateState   ;if wall speed !=0 after decrement jump to gameUpdateWState (skip move walls)
	call moveWalls    ;otherwise call move walls to update wall position 
	mov wall_spped,WALLS_SPEED  
	
gampeUpdateState:   ; check healthA and healthB if any of them are zero 
	cmp healthA,0
	je gameUpdateB2 ;player 2 won
	cmp healthB,0
	je gameUpdateA1 ;player 1 won 
	
gameUpdateDone: ;normal exit case 
	xor ax,ax   ; ax = 0  
	ret
gameUpdateA1: ;if player b health is zero player 1 won 
	mov ax,1  ;set ax to indicate player 1 won 
	ret
gameUpdateB2: ;if player a health is zero player 2 won 
	mov ax,2  ;set ax to indicate player 2 won 
	ret
gameUpdate endp

moveWalls proc
	
	mov al,wall_location
	mov bl,160
	mul bl 
	mov bl,WALLS_COL
	mov bh,0
	shl bx,1
	add bx,ax 
	
	cmp wall_direction,0  ;checks direction of the wall 
	je moveWallsDD   ;if zero it jumps to moveWallsDD which means down direction 
	; here up direction 
	; check if pos 0
	cmp wall_location,0
	jle moveWallsDXor  ;if wall location is less than or equal to zero the wall will start moving up 
	; set segment 
	mov ax,0b800h
	mov ds,ax          ;text video memory 
	   
	   
	   
	;this code is for the wall and the color (yellow)
	;draws a piece of the wall above or below it    
	mov ax,0f20h
	mov [bx-160],ax 
	mov ax,0ef20h
	mov [bx+320],ax
	; return segment 
	mov ax,@data
	mov ds,ax
	dec wall_location ; wall_location -- moves the wall up by 1 location 
	ret
moveWallsDD:
	; here down direction  
	; check if pos not 25 - HOLE_WIDTH
	cmp wall_location,25-HOLE_WIDTH
	jge moveWallsDXor   ;if wall location >=25-hole_width, jumps to flip direction  
	
	
	; set video segment 
	mov ax,0b800h
	mov ds,ax
	
	mov ax,0f20h
	mov [bx+480],ax ;makes the gap between the wall 
	mov ax,0ef20h
	mov [bx],ax
	
	; return segment 
	mov ax,@data
	mov ds,ax
	inc wall_location ; wall_location ++ moves te wall 1 row down 
	ret
moveWallsDXor:
	; return segment 
	mov ax,@data
	mov ds,ax
	xor wall_direction,1
	ret
moveWalls endp
	
ClearWinBullet proc

	; set text-mode video segment 
	mov ax,0b800h
	mov ds,ax 
	
	
	
	; clear bullet A
	mov al,BULLETA_START_Y  ;start postion bullet player 1 (y psotion)
	mov bl,160          ;each text row= 160 bytes (2 bytes per column * 80 columns)
	mul bl
	mov bx,ax ; bx = BULLETA_START_Y * 160 
	mov al,bulletA_location
	mov ah,0
	shl ax,1 ; ax = bulletA_location * 2  (text mode uses 2 bytes per cell
	add bx,ax   
	mov ax,0f20h ;space character with color 
	mov [bx],ax  ;write that to video memory earsing bullet player 1 
	
	; clear bullet B 
	mov al,BULLETB_START_Y
	mov bl,160
	mul bl
	mov bx,ax ; bx = BULLETB_START_Y * 160 
	mov al,bulletB_location
	mov ah,0
	shl ax,1 ; ax = bulletB_location * 2
	add bx,ax 
	mov ax,0f20h
	mov [bx],ax
	
	; clear win message 
	mov al,WIN_Y 
	mov bl,160
	mul bl
	mov bx,ax ; bx = WIN_Y * 160 
	mov ax,WIN_X
	shl ax,1 
	add bx,ax ; bx = WIN_Y * 160 + WIN_X * 2
	mov ax,0f20h
	
	mov cx,WIN_LEN
ClearWinBulletloop:
	mov [bx],ax
	add bx,2
	loop ClearWinBulletloop
	
	; return segment
	mov ax,@data
	mov ds,ax
	
	ret
ClearWinBullet endp

bulletBUpdate proc
	; we check if wall 
	mov dl,bulletB_location
	cmp dl,WALLS_COL+1
	je bulletBUpdateW
	cmp dl,0
	jle bulletBUpdateDis
	jmp bulletBUpdateU
bulletBUpdateW:
	; we check if wall or hole 
	; set segment 
	mov ax,0b800h
	mov ds,ax
	mov al,BULLETB_START_Y
	mov bl,160
	mul bl
	mov dh,0
	shl dx,1 ; dx = bulletB_location * 2
	add ax,dx 
	mov bx,ax 
	cmp byte [bx-1],0efh ; comapre it with yellow  
	je bulletBUpdateD ; it is wall we need to disappear it
	jmp bulletBUpdateDD
bulletBUpdateU:
	; set segment 
	mov ax,0b800h
	mov ds,ax
	mov al,BULLETB_START_Y
	mov bl,160
	mul bl
	mov dh,0
	shl dx,1 ; dx = bulletB_location * 2
	add ax,dx 
	mov bx,ax 
bulletBUpdateDD:
	mov byte [bx+1],0fh ; make current black 
	mov byte [bx-1],04fh ; make next red 
	; return segment 
	mov ax,@data
	mov ds,ax 
	; update position
	dec bulletB_location
	ret
bulletBUpdateDis:
	; disappear
	; set segment 
	mov ax,0b800h
	mov ds,ax
	mov al,BULLETB_START_Y
	mov bl,160
	mul bl
	mov dh,0
	shl dx,1 ; dx = bulletB_location * 2
	add ax,dx 
	mov bx,ax 
	mov byte [bx+1],0fh ; make current black 
	; return segment 
	mov ax,@data
	mov ds,ax 
	; decreament healthA
	dec healthA
	; make state to zero 
	mov bulletB_state,0
	; draw heath1 
	mov ax,HEALTHA_LOCATION 
	mov cl,healthA
	xor ch,ch 
	call HeathCounter
	ret 
bulletBUpdateD:
	mov byte [bx+1],0fh ; make current black 
	; return segment 
	mov ax,@data
	mov ds,ax 
	; make state to zero 
	mov bulletB_state,0
	ret 
bulletBUpdate endp

bulletAUpdate proc
	; we check if wall 
	mov dl,bulletA_location
	cmp dl,WALLS_COL-1
	je bulletAUpdateW
	cmp dl,79
	jge bulletAUpdateDis
	jmp bulletAUpdateU
bulletAUpdateW:
	; we check if wall or hole 
	; set segment 
	mov ax,0b800h
	mov ds,ax
	mov al,BULLETA_START_Y
	mov bl,160
	mul bl
	mov dh,0
	shl dx,1 ; dx = bulletA_location * 2
	add ax,dx 
	mov bx,ax 
	cmp byte [bx+3],0efh ; comapre it with yellow  
	je bulletAUpdateD ; it is wall we need to disappear it
	jmp bulletAUpdateDD
bulletAUpdateU:
	; set segment 
	mov ax,0b800h
	mov ds,ax
	mov al,BULLETA_START_Y
	mov bl,160
	mul bl
	mov dh,0
	shl dx,1 ; dx = bulletA_location * 2
	add ax,dx 
	mov bx,ax 
bulletAUpdateDD:
	mov byte [bx+1],0fh ; make current black 
	mov byte [bx+3],01fh ; make next blue 
	; return segment 
	mov ax,@data
	mov ds,ax 
	; update position
	inc bulletA_location
	ret
bulletAUpdateDis:
	; disappear
	; set segment 
	mov ax,0b800h
	mov ds,ax
	mov al,BULLETA_START_Y
	mov bl,160
	mul bl
	mov dh,0
	shl dx,1 ; dx = bulletA_location * 2
	add ax,dx 
	mov bx,ax 
	
	mov byte [bx+1],0fh ; make current black 
	; return segment 
	mov ax,@data
	mov ds,ax 
	; decreament healthB
	dec healthB
	; make state to zero 
	mov bulletA_state,0
	; draw heath1 
	mov ax,HEALTHB_LOCATION 
	mov cl,healthB
	xor ch,ch 
	call HeathCounter
	ret 
	
bulletAUpdateD:
	mov byte [bx+1],0fh ; make current black 
	; return segment 
	mov ax,@data
	mov ds,ax 
	; make state to zero 
	mov bulletA_state,0
	ret 
bulletAUpdate endp

HeathCounter proc
	; set segment 
	mov dx,0b800h
	mov ds,dx
	; al = x position of health
	; cl = counter of health
	cmp cl,5
	ja HeathCounterD
	mov ah,0 
	shl ax,1 ; ax = x*2 
	mov bx,ax 
	add bx,160 ; bx = 160+x*2 
	mov dx,cx 
	jcxz HeathCounterL2I
	mov ax,0f2ah ; al = '*'
HeathCounterL1:
	mov [bx],ax 
	add bx,2 ; go to next 
	loop HeathCounterL1
HeathCounterL2I:
	mov cx,5
	sub cx,dx ; cx = n - 5
	jcxz HeathCounterD
	mov ax,0f20h ; al = ' '
HeathCounterL2:
	mov [bx],ax 
	add bx,2 ; go to next 
	loop HeathCounterL2
HeathCounterD:
	; return segment
	mov cx,@data
	mov ds,cx
	ret
HeathCounter endp
	
drawGame proc
	mov healthA,5
	mov healthB,5
	mov bulletA_location,0
	mov bulletA_state,0
	mov bulletB_location,0
	mov bulletB_state,0
	mov wall_location,0 
	mov wall_direction,0 ; 0 mean down 1 mean up 
	; draw "HEALTH" at (1,HEALTHA_LOCATION-7)
	lea dx,healthMsg
	mov cx,0fh
	mov al,HEALTHA_LOCATION-7
	mov ah,1
	call printString
	; draw heath1 
	mov ax,HEALTHA_LOCATION
	mov cl,healthA
	xor ch,ch 
	call HeathCounter
	
	; draw "HEALTH" at (1,HEALTHB_LOCATION-7)
	lea dx,healthMsg
	mov cx,0fh
	mov al,HEALTHB_LOCATION-7
	mov ah,1
	call printString
	; draw heath2 
	mov ax,HEALTHB_LOCATION 
	mov cl,healthB
	xor ch,ch 
	call HeathCounter
	
	; draw walls 
	call drawWalls
	
	; draw player 1
	mov al,0
	mov ah,5
	mov dl,5
	mov dh,10
	mov cx,1fh
	call drawRectangle
	
	; draw player 2
	mov al,74
	mov ah,12
	mov dl,5
	mov dh,10
	mov cx,4fh
	call drawRectangle
	
	ret
drawGame endp

drawWalls proc
	
	mov ax,HOLE_WIDTH
	mov bl,160
	mul bl ; ax =  HOLE_WIDTH * 160 
	mov bx,ax
	mov ax,WALLS_COL
	shl ax,1 
	add bx,ax ; bx = HOLE_WIDTH * 160  + WALLS_COL * 2
	mov cx,25
	sub cx,HOLE_WIDTH
	
	; set segment 
	mov ax,0b800h
	mov ds,ax
	mov ax,0ef20h 
drawWallsL:
	mov [bx],ax 
	add bx,160
	loop drawWallsL
	
	; return segment 
	mov ax,@data
	mov ds,ax
	ret
drawWalls endp
	 
printString proc
	; dx = address of string that we need to print 
	; cx = color 
	; ax = al = x  ah = y 
	
	; set segment 
	mov si,0b800h
	mov ds,si 
	
	mov si,ax ; si = xy 
	mov al,ah 
	mov bl,160
	mul bl ; ax = y * 160 
	mov bx,si 
	mov bh,0 
	shl bx,1 ; bx = x * 2 
	add bx,ax ; bx = y * 160 + x * 2
	mov di,bx
	mov si,dx 
	mov ah,cl 
printStringLoop:
	mov al,es:[si]
	cmp al,0
	je printStringDone
	mov [di],ax
	inc si
	add di,2	
	jmp printStringLoop
printStringDone:
	; return segment
	mov cx,@data
	mov ds,cx
	
	ret
printString endp

drawRectangle proc 
	; ax ==> al = x , ah = y 
	; cx = color 
	; dx ==> dh = width , dl = height 
	
	; set segment 
	mov bx,0b800h
	mov ds,bx
	
	mov si,ax 
	
	mov al,ah 
	mov bl,160 
	mul bl ; ax = y * 160 
	mov bx,ax 
	
	mov ax,si 
	mov ah,0
	shl ax,1 ; ax = x * 2 
	
	add bx,ax ; bx = y * 160 + x * 2 
	
	mov al,dl 
	mov ah,0 
	mov si,ax ; si = height
	
	mov dl,dh 
	mov dh,0 ; dx = width
	
	mov al,20h 
	mov ah,cl 
	
	cmp si,0 
	jle drawRectangleD
	cmp dl,0
	jle drawRectangleD
	
drawRectangleL1:
	mov cx,si 
	push bx
drawRectangleL2:
	mov [bx],ax
	add bx,2
	loop drawRectangleL2
	pop bx 
	add bx,160
	dec dx
	jne drawRectangleL1
	
drawRectangleD:
	; return segment 
	mov ax,@data
	mov ds,ax
	ret
drawRectangle endp 
	
end main