[org 0x0100]

    jmp start_program      

; ==============================================================================
; 1. DATA SECTION - GLOBAL VARIABLES & CONFIGURATION
; ==============================================================================

game_title:       db 'ATARI BREAKOUT ARCADE',0
rule_header:      db '--- GAME INSTRUCTIONS ---',0
rule_1:           db '1. Controls: Left/Right Arrows',0
rule_2:           db '2. Objective: Break all Bricks',0
rule_3:           db '3. Score: 10 Pts per Brick',0
rule_4:           db '4. Levels: 1 (Clear to Win)',0
rule_5:           db '5. Health: 3 Lives Total',0        
rule_6:           db '6. Life Lost: If Ball Drops',0  

btn_start:        db 'Press ENTER : Start Game',0
btn_exit:         db 'Press ESC   : Exit Game',0

lbl_score:        db 'SCORE: ',0
lbl_lives:        db 'LIVES: ',0
msg_gameover:     db 'GAME OVER - FINAL SCORE: ',0
msg_win:          db 'YOU WIN! - SCORE: ',0
msg_restart:      db 'Press SPACE to Menu',0


; To change the rainbow border colors, edit these hex codes (0x00 to 0x0F).
border_colors:    db 0x09, 0x0A, 0x0B, 0x0C, 0x0D, 0x0E, 0x0F, 0x0C, 0 

; To change brick row colors (Top to Bottom), edit these 4 bytes.
row_colors:       db 0x04, 0x06, 0x0E, 0x02 

paddle_x:       dw 35           ; Current Column Position of Paddle (0-79)

; Change '9' to '5' for Hard Mode or '11' for Easy Mode.
paddle_width:   dw 11            
paddle_row:     db 23           ; Row where paddle stays (0-24)

ball_x:         dw 39           ; Ball X Position
ball_y:         dw 22           ; Ball Y Position
ball_vel_x:     dw 1            ; Horizontal Speed (-1=Left, 1=Right)
ball_vel_y:     dw -1           ; Vertical Speed (-1=Up, 1=Down)

score:          dw 0         
; Change '3' to '5' to give the player more chances.
lives:          db 3            
game_running:   db 0           


clear_screen:
    pusha
    push es
    mov ax, 0xB800     
    mov es, ax
    xor di, di
    mov ax, 0x0720     
    mov cx, 2000      
    rep stosw         
    pop es
    popa
    ret

calc_addr:
    push ax
    push dx
    mov al, 80
    mul dh
    xor dh, dh
    add ax, dx
    shl ax, 1
    mov di, ax
    pop dx
    pop ax
    ret

strlen:
    push bp
    mov bp, sp
    push es
    push cx
    push di
    push ds
    pop es
    mov di, [bp+4]
    xor al, al
    mov cx, 0xffff
    repne scasb
    mov ax, 0xffff
    sub ax, cx
    dec ax
    pop di
    pop cx
    pop es
    pop bp
    ret 2

; --- Print String ---
; Inputs: SI=String, DH=Row, DL=Col, AH=Color Attribute
print_str:
    pusha
    push es
    
    mov bx, ax        
    
    push 0xB800
    pop es            
    
    call calc_addr     
    
    mov ax, bx          
    push ax             
    push si
    call strlen        
    mov cx, ax         
    pop ax             
    
    cmp cx, 0
    je skip_print
    and ah, 0x0F       
    
print_loop:
    lodsb             
    stosw           
    loop print_loop
skip_print:
    pop es
    popa
    ret

; --- Print Number ---
; Inputs: AX=Number, DH=Row, DL=Col, BL=Color Attribute
print_num:
    pusha
    push es
  
    push 0xB800
    pop es
    
    xor bh, bh
    mov si, bx          
   
    push ax             
    call calc_addr     
    pop ax            
    
    mov bx, 10
    mov cx, 0
    
next_digit_loop:
    xor dx, dx
    div bx             
    push dx            
    inc cx         
    cmp ax, 0
    jne next_digit_loop
    
    mov ax, si          
    mov ah, al         
    and ah, 0x0F       
    
draw_digits_loop:
    pop dx           
    add dl, '0'       
    mov al, dl       
    stosw             
    loop draw_digits_loop
    
    pop es
    popa
    ret

; --- GAME SPEED CONTROL ---

delay_frame:
    push cx
    push dx
    mov cx,0x07      ;delay factor    
delay_out:
    mov dx, 0x08000      ; ~32k loops (Inner Delay)
delay_in:
    dec dx
    jnz delay_in
    loop delay_out
    pop dx
    pop cx
    ret

; --- SOUND GENERATION ---

play_sound:
    pusha
    mov al, 0xB6       
    out 0x43, al
    mov ax, di          
    out 0x42, al     
    mov al, ah
    out 0x42, al        ; High Byte
    in al, 0x61         ; Read Speaker Port
    or al, 0x03         ; Turn ON Speaker
    out 0x61, al
sound_wait:
    push cx
    mov cx, 1000        ; Duration Scaling
inner_snd:
    loop inner_snd
    pop cx
    loop sound_wait
    in al, 0x61
    and al, 0xFC        ; Turn OFF Speaker
    out 0x61, al
    popa
    ret

; ==============================================================================
; 3. DRAWING ROUTINES
; ==============================================================================

draw_hud:
    pusha
    push es
    push cx
    push 0xb800
    pop es
    mov di,160
    mov ah,0x44
    mov al,0xC9
    stosw
    mov cx,78
    mov ax,0x44CD
    rep stosw
     mov ah,0x44
    mov al,0xBB
    stosw
    pop cx
    pop es
    mov si, lbl_score
    mov dh, 0
    mov dl, 1
    mov ah, 0x0B        
    call print_str
    
    mov ax, [score]
    mov dh, 0
    mov dl, 8
    mov bl, 0x0E       
    call print_num
    
    mov si, lbl_lives
    mov dh, 0
    mov dl, 65
    mov ah, 0x0B        
    call print_str
    
    xor ax, ax
    mov al, [lives]
    mov dh, 0
    mov dl, 72
    mov bl, 0x0E     
    call print_num
    popa
    ret

draw_paddle:
    pusha
    push es
    mov ax, 0xB800
    mov es, ax
    mov dh, [paddle_row]
    mov ax, [paddle_x]
    mov dl, al
    call calc_addr
    mov cx, [paddle_width]
    mov ah, 0x03    ;paddle color
    mov al, 0xB2       ; paddle typpe
    rep stosw
    pop es
    popa
    ret

clear_paddle:
    pusha
    push es
    mov ax, 0xB800
    mov es, ax
    mov dh, [paddle_row]
    mov ax, [paddle_x]
    mov dl, al
    call calc_addr
    mov cx, [paddle_width]
    mov ax, 0x0720   
    rep stosw
    pop es
    popa
    ret

draw_ball:
    pusha
    push es
    mov ax, 0xB800
    mov es, ax
    mov dh, [ball_y]
    mov ax, [ball_x]
    mov dl, al
    call calc_addr
    mov word [es:di], 0x0F07 
    pop es
    popa
    ret

    ; clear ball on screen

clear_ball:
    pusha
    push es
    mov ax, 0xB800
    mov es, ax
    mov dh, [ball_y]
    mov ax, [ball_x]
    mov dl, al
    call calc_addr
    mov word [es:di], 0x0720 
    pop es
    popa
    ret

    ;draw bricks on screen

draw_bricks:
    pusha
    push es
    mov ax, 0xB800
    mov es, ax
    mov dh, 3          
    mov si, row_colors
    mov cx, 5           ; Number of Rows
row_loop:
    mov dl, 2          
    push cx
    mov bl, [si]        ; Get Color for current row
    mov cx, 13          ; Number of Bricks per Row
brick_loop:
    call calc_addr
    push cx
 
    mov ah, bl
    mov al, 0xB1        ; Left side: Dithered
    stosw
    stosw
    mov al, 0xDB        ; Center: Solid
    or ah, 0x08         ; Add High Intensity (Brighten Center)
    stosw
    and ah, 0xF7        ; Remove High Intensity
    mov al, 0xB1        ; Right side: Dithered
    stosw
    stosw
    pop cx
    add dl, 6          
    loop brick_loop
    pop cx
    inc si
    inc dh              ; Next row down
    inc dh              ; Add blank line between rows
    loop row_loop
    pop es
    popa
    ret

    ;mov ball position

reset_ball:
    mov word [ball_x], 39
    mov word [ball_y], 20
    mov word [ball_vel_x], 0  ; Reset Angle to Straight Up
    mov word [ball_vel_y], -1
    ret

    ; take input for moving paddle

handle_input:
    mov ah, 01h         ; Peek Keyboard
    int 16h
    jz no_input
    mov ah, 00h         ; Read Key
    int 16h
    cmp ah, 0x4B        ; Left Arrow
    je go_left
    cmp ah, 0x4D        ; Right Arrow
    je go_right
    cmp al, 27          ; ESC Key
    je stop_req
    jmp no_input

go_left:
    cmp word [paddle_x], 1
    jle no_input
    call clear_paddle
    sub word [paddle_x], 3  ;  Paddle Speed controller
    call draw_paddle
    jmp no_input

go_right:
    cmp word [paddle_x], 70 ; Limit = 79 - Paddle_Width(9)
    jge no_input
    call clear_paddle
    add word [paddle_x], 2  ; Paddle Speed
    call draw_paddle
    jmp no_input

stop_req:
    mov byte [game_running], 0
no_input:
    ret

update_ball:
    call clear_ball
    
    mov ax, [ball_vel_x]
    add [ball_x], ax
    mov ax, [ball_vel_y]
    add [ball_y], ax

    ; Wall Collisions
    cmp word [ball_x], 78
    jge hit_side_r
    cmp word [ball_x], 1
    jle hit_side_l
    cmp word [ball_y], 1
    jle hit_top
    cmp word [ball_y], 24
    jge ball_dropped_lbl
    
    jmp check_paddle

ball_dropped_lbl:
    jmp ball_dropped

hit_side_r:
    neg word [ball_vel_x]
    jmp check_paddle
hit_side_l:
    neg word [ball_vel_x]
    jmp check_paddle
hit_top:
    neg word [ball_vel_y]
    jmp check_paddle

ball_dropped:
    mov di, 1000        ; Low Pitch Sound for Error
    mov cx, 2000
    call play_sound
    
    dec byte [lives]
    call draw_hud       ; UPDATE HUD IMMEDIATELY
    
    cmp byte [lives], 0
    je game_over
    call reset_ball
    call delay_frame
    call delay_frame
    ret

game_over:
    jmp show_game_over

check_paddle:
    mov al, [paddle_row]
    dec al
    cmp byte [ball_y], al
    jne check_brick
    
    mov ax, [paddle_x]
    cmp [ball_x], ax
    jl check_brick
    add ax, [paddle_width]
    cmp [ball_x], ax
    jg check_brick

    ; --- PADDLE HIT ---
    mov di, 4000        ; Medium Pitch Sound for Paddle
    mov cx, 200
    call play_sound
    neg word [ball_vel_y]
    
    ; --- ANGLE LOGIC ---
    mov ax, [ball_x]
    sub ax, [paddle_x]  ; Calculate offset (0 to 8)
    
    cmp ax, 4
    je set_str          ; Center hit (4) -> Straight
    cmp ax, 2
    jl set_fast_l       ; Edge hit (0,1) -> Fast Left
    cmp ax, 4
    jl set_norm_l       ; Inner hit (2,3) -> Normal Left
    cmp ax, 6
    jle set_norm_r      ; Inner hit (5,6) -> Normal Right
    jmp set_fast_r      ; Edge hit (7,8) -> Fast Right

set_str:
    mov word [ball_vel_x], 0
    jmp check_brick
set_norm_l:
    mov word [ball_vel_x], -1
    jmp check_brick
set_fast_l:
    mov word [ball_vel_x], -2 ; [CONFIG] Velocity -2 for wide angle
    jmp check_brick
set_norm_r:
    mov word [ball_vel_x], 1
    jmp check_brick
set_fast_r:
    mov word [ball_vel_x], 2  ; [CONFIG] Velocity 2 for wide angle
    jmp check_brick

check_brick:
    push es
    mov ax, 0xB800
    mov es, ax
    mov dh, byte [ball_y]
    mov ax, [ball_x]
    mov dl, al
    call calc_addr
    mov ax, [es:di]     ; Read what is at the ball position
    
    cmp al, 0x20        ; Empty space?
    je no_hit
    cmp al, 0x09        ; Ball itself?
    je no_hit
    cmp al, 0xB2        ; Paddle?
    je no_hit
    
    ; --- BRICK HIT ---
    mov di, 2000        ; High Pitch Sound for Brick
    mov cx, 100
    call play_sound
    mov word [es:di], 0x0720 ; Erase brick
    add word [score], 10
    call draw_hud       ; UPDATE HUD IMMEDIATELY
    neg word [ball_vel_y]
no_hit:
    pop es
    ret

    ; draw menu box 

draw_box_triple:
    pusha
    call draw_box_single
    inc dh
    inc dl
    sub cx, 2
    cmp cx, 0
    jle done_triple
    sub bx, 2
    cmp bx, 0
    jle done_triple
    call draw_box_single
    inc dh
    inc dl
    sub cx, 2
    cmp cx, 0
    jle done_triple
    sub bx, 2
    cmp bx, 0
    jle done_triple
    call draw_box_single
done_triple:
    popa
    ret

draw_box_single:
    pusha
    push es
    mov ax, 0xB800
    mov es, ax
    mov si, border_colors
    call calc_addr
    push cx
loop_t:
    call next_color
    mov al, 0xDB
    stosw
    loop loop_t
    pop cx
    push dx
    add dh, bl
    call calc_addr
    push cx
loop_b:
    call next_color
    mov al, 0xDB
    stosw
    loop loop_b
    pop cx
    pop dx
    call calc_addr
    push bx
loop_l:
    call next_color
    mov al, 0xDB
    mov [es:di], ax
    add di, 160
    dec bx
    jnz loop_l
    pop bx
    call calc_addr
    mov ax, cx
    shl ax, 1
    add di, ax
    sub di, 2
    push bx
loop_r:
    call next_color
    mov al, 0xDB
    mov [es:di], ax
    add di, 160
    dec bx
    jnz loop_r
    pop bx
    pop es
    popa
    ret

next_color:
    mov ah, [si]
    inc si
    cmp byte [si], 0
    jne ret_col
    mov si, border_colors
ret_col:
    ret

 ; ==============================================================================
;    Menu
; ==============================================================================

draw_welcome:
    call clear_screen
    mov si, game_title
    mov dh, 1
    mov dl, 30
    mov ah, 0x0B
    call print_str
    
    mov dh, 3
    mov dl, 15
    mov cx, 50
    mov bx, 13
    call draw_box_triple
    
    ; UNIQUE COLORS FOR RULES
    mov si, rule_header
    mov dh, 5
    mov dl, 28
    mov ah, 0x0F        ; White
    call print_str
    mov si, rule_1
    mov dh, 7
    mov dl, 25
    mov ah, 0x0A        ; Green
    call print_str
    mov si, rule_2
    inc dh
    mov ah, 0x03        ; Cyan
    call print_str
    mov si, rule_3
    inc dh
    mov ah, 0x0E        ; Yellow
    call print_str
    mov si, rule_4
    inc dh
    mov ah, 0x0D        ; Magenta
    call print_str
    mov si, rule_5
    inc dh
    mov ah, 0x0C        ; Red
    call print_str
    mov si, rule_6
    inc dh
    mov ah, 0x06        ; Brown
    call print_str

    ; Start Button (Yellow Text)
    mov dh, 17
    mov dl, 15
    mov cx, 50
    mov bx, 5
    call draw_box_triple
    mov si, btn_start
    mov dh, 19
    mov dl, 28
    mov ah, 0x0E        ; Yellow
    call print_str

    ; Exit Button (Red Text)
    mov dh, 22
    mov dl, 15
    mov cx, 50
    mov bx, 3
    call draw_box_triple
    mov si, btn_exit
    mov dh, 23
    mov dl, 28
    mov ah, 0x0C        ; Red
    call print_str
    ret

show_game_over:
    call clear_screen
    mov dh, 8
    mov dl, 15
    mov cx, 50
    mov bx, 8
    call draw_box_triple
    
    mov si, msg_gameover
    mov dh, 10
    mov dl, 20
    mov ah, 0x0C        ; Red Text
    call print_str
    
    mov ax, [score]
    mov dh, 10
    mov dl, 50
    mov bl, 0x0E        ; Yellow Score
    call print_num
    
    mov si, msg_restart
    mov dh, 12
    mov dl, 28
    mov ah, 0x0A        ; Green Prompt
    call print_str
    
wait_res:
    mov ah, 0
    int 16h
    cmp al, 32
    je restart_jmp
    jmp wait_res

restart_jmp:
    jmp main_menu



start_program:
    mov ax, 0003h      
    int 10h
    mov ax, cs
    mov ds, ax
    mov es, ax
    mov sp, 0xFFFE

main_menu:
    call draw_welcome
    
menu_wait:
    mov ah, 0
    int 16h
    cmp al, 13          ; Enter Key
    je start_game
    cmp al, 27          ; Esc Key
    je exit_dos
    jmp menu_wait

start_game:
    call clear_screen
    mov word [score], 0
    mov byte [lives], 3
    mov byte [game_running], 1
    call reset_ball
    
    call draw_hud
    call draw_bricks
    call draw_paddle
    call draw_ball

loop_game:
    cmp byte [game_running], 0
    je main_menu
    call handle_input
    call update_ball
    call draw_paddle
    call draw_ball
    call delay_frame
    jmp loop_game

exit_dos:
    mov ax, 0x4c00
    int 0x21
