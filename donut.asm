bits 32

extern _GetStdHandle@4
extern _WriteConsoleA@20
extern _Sleep@4
extern _ExitProcess@4

global _start

%define SCREEN_W   80
%define SCREEN_H   25
%define BUF_SIZE   (SCREEN_W * SCREEN_H)
%define STD_OUTPUT_HANDLE 0xFFFFFFF5

section .data
rad1            dq      1.0
rad2            dq      2.0
dist_k2         dq      5.0
scale_k1        dq      30.0

theta_step      dq      0.07
phi_step        dq      0.02
two_pi          dq      6.283185307179586

A_step          dq      0.04
B_step          dq      0.02

half            dq      0.5
eight           dq      8.0

lum_chars       db      ".,-~:;=!*#$@"
LUM_COUNT       equ     12


cursor_home     db      27, "[H"
CURSOR_HOME_LEN equ     3

clear_screen    db      27, "[2J", 27, "[H"
CLEAR_SCREEN_LEN equ     7

newline         db      13, 10

sleep_ms        dd      50

screen_w_half   dd      40
screen_h_half   dd      12

section .bss
A_angle         resq    1
B_angle         resq    1

cosA            resq    1
sinA            resq    1
cosB            resq    1
sinB            resq    1
cosTheta        resq    1
sinTheta        resq    1
cosPhi          resq    1
sinPhi          resq    1

theta           resq    1
phi             resq    1

circleX         resq    1
circleY         resq    1
x_val           resq    1
y_val           resq    1
z_val           resq    1
ooz             resq    1
L_val           resq    1

xp_int          resd    1
yp_int          resd    1
lum_idx         resd    1

screen          resb    BUF_SIZE
zbuffer         resq    BUF_SIZE

stdout_h        resd    1
bytes_written   resd    1

section .text

_start:
	push    STD_OUTPUT_HANDLE
	call    _GetStdHandle@4
	mov     [stdout_h], eax

	fldz
	fstp    qword [A_angle]
	fldz
	fstp    qword [B_angle]

	push    0
	push    bytes_written
	push    CLEAR_SCREEN_LEN
	push    clear_screen
	push    dword [stdout_h]
	call    _WriteConsoleA@20

main_loop:
	call    render_frame
	call    print_screen

	fld     qword [A_angle]
	fadd    qword [A_step]
	fstp    qword [A_angle]

	fld     qword [B_angle]
	fadd    qword [B_step]
	fstp    qword [B_angle]

	push    dword [sleep_ms]
	call    _Sleep@4

	jmp     main_loop


render_frame:
	push    ebp
	mov     ebp, esp
	push    ebx
	push    esi
	push    edi

	mov     edi, screen
	mov     ecx, BUF_SIZE
	mov     al, ' '
	rep     stosb

	mov     edi, zbuffer
	mov     ecx, BUF_SIZE * 2
	xor     eax, eax
	rep     stosd

	fld     qword [A_angle]
	fsincos
	fstp    qword [cosA]
	fstp    qword [sinA]

	fld     qword [B_angle]
	fsincos
	fstp    qword [cosB]
	fstp    qword [sinB]

	fldz
	fstp    qword [theta]

theta_loop:
	fld     qword [two_pi]
	fld     qword [theta]
	fcomip  st0, st1
	fstp    st0
	jae     theta_done

	fld     qword [theta]
	fsincos
	fstp    qword [cosTheta]
	fstp    qword [sinTheta]

	fld     qword [rad1]
	fmul    qword [cosTheta]
	fadd    qword [rad2]
	fstp    qword [circleX]

	fld     qword [rad1]
	fmul    qword [sinTheta]
	fstp    qword [circleY]

	fldz
	fstp    qword [phi]

phi_loop:
	fld     qword [two_pi]
	fld     qword [phi]
	fcomip  st0, st1
	fstp    st0
	jae     phi_done

	fld     qword [phi]
	fsincos
	fstp    qword [cosPhi]
	fstp    qword [sinPhi]

	fld     qword [cosB]
	fmul    qword [cosPhi]
	fld     qword [sinA]
	fmul    qword [sinB]
	fmul    qword [sinPhi]
	faddp   st1, st0
	fmul    qword [circleX]
	fld     qword [circleY]
	fmul    qword [cosA]
	fmul    qword [sinB]
	fsubp   st1, st0
	fstp    qword [x_val]

	fld     qword [sinB]
	fmul    qword [cosPhi]
	fld     qword [sinA]
	fmul    qword [cosB]
	fmul    qword [sinPhi]
	fsubp   st1, st0
	fmul    qword [circleX]
	fld     qword [circleY]
	fmul    qword [cosA]
	fmul    qword [cosB]
	faddp   st1, st0
	fstp    qword [y_val]

	fld     qword [dist_k2]
	fld     qword [cosA]
	fmul    qword [circleX]
	fmul    qword [sinPhi]
	faddp   st1, st0
	fld     qword [circleY]
	fmul    qword [sinA]
	faddp   st1, st0
	fstp    qword [z_val]

	fld1
	fdiv    qword [z_val]
	fstp    qword [ooz]

	fild    dword [screen_w_half]
	fld     qword [scale_k1]
	fmul    qword [ooz]
	fmul    qword [x_val]
	faddp   st1, st0
	fistp   dword [xp_int]
	mov     ebx, [xp_int]

	fild    dword [screen_h_half]
	fld     qword [scale_k1]
	fmul    qword [ooz]
	fmul    qword [y_val]
	fmul    qword [half]
	fsubp   st1, st0
	fistp   dword [yp_int]
	mov     esi, [yp_int]

	fld     qword [cosPhi]
	fmul    qword [cosTheta]
	fmul    qword [sinB]
	fld     qword [cosA]
	fmul    qword [cosTheta]
	fmul    qword [sinPhi]
	fsubp   st1, st0
	fld     qword [sinA]
	fmul    qword [sinTheta]
	fsubp   st1, st0
	fld     qword [cosA]
	fmul    qword [sinTheta]
	fld     qword [cosTheta]
	fmul    qword [sinA]
	fmul    qword [sinPhi]
	fsubp   st1, st0
	fmul    qword [cosB]
	faddp   st1, st0
	fstp    qword [L_val]

	fldz
	fld     qword [L_val]
	fcomip  st0, st1
	fstp    st0
	jbe     skip_pixel

	cmp     ebx, 0
	jl      skip_pixel
	cmp     ebx, SCREEN_W
	jge     skip_pixel

	cmp     esi, 0
	jl      skip_pixel
	cmp     esi, SCREEN_H
	jge     skip_pixel

	mov     eax, esi
	imul    eax, SCREEN_W
	add     eax, ebx
	mov     edi, eax

	fld     qword [ooz]
	fld     qword [zbuffer + edi*8]
	fcomip  st0, st1
	fstp    st0
	jae     skip_pixel

	fld     qword [ooz]
	fstp    qword [zbuffer + edi*8]

	fld     qword [L_val]
	fmul    qword [eight]
	fistp   dword [lum_idx]
	mov     eax, [lum_idx]

	cmp     eax, LUM_COUNT
	jl      lum_check_low
	mov     eax, LUM_COUNT - 1

lum_check_low:
	test    eax, eax
	jge     lum_ok
	xor     eax, eax

lum_ok:
	mov     dl, [lum_chars + eax]
	mov     [screen + edi], dl

skip_pixel:
	fld     qword [phi]
	fadd    qword [phi_step]
	fstp    qword [phi]
	jmp     phi_loop

phi_done:
	fld     qword [theta]
	fadd    qword [theta_step]
	fstp    qword [theta]
	jmp     theta_loop

theta_done:
	pop     edi
	pop     esi
	pop     ebx
	mov     esp, ebp
	pop     ebp
	ret

print_screen:
	push    ebp
	mov     ebp, esp
	push    ebx

	push    0
	push    bytes_written
	push    CURSOR_HOME_LEN
	push    cursor_home
	push    dword [stdout_h]
	call    _WriteConsoleA@20

	xor     ebx, ebx
    
print_row_loop:
	cmp     ebx, SCREEN_H
	jge     print_done

	mov     eax, ebx
	imul    eax, SCREEN_W
	add     eax, screen

	push    0
	push    bytes_written
	push    SCREEN_W
	push    eax
	push    dword [stdout_h]
	call    _WriteConsoleA@20

	push    0
	push    bytes_written
	push    2
	push    newline
	push    dword [stdout_h]
	call    _WriteConsoleA@20

	inc     ebx
	jmp     print_row_loop

print_done:
	pop     ebx
	mov     esp, ebp
	pop     ebp
	ret