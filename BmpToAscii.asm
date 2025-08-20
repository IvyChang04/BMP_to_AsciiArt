;============================================================================
; 組合語言期末專題 ascii art
; 讀取圖片並轉換輸出成 ASCII 圖像，可選擇要不要左右翻轉圖片
; Authors: 
;   109502511 羅孟妍、109502509 張宇玟
; Warning:
; 	輸入檔案名稱應該為'picture/filename.bmp'
;   將檔案儲存在 ./picture 資料夾下
;	圖片寬度應為 4 的倍數！且不可超過300px*300px
; 功能:
;   1. 輸入檔案名稱(picture/filename.bmp)
;   2. 選擇要不要左右翻轉(輸入0->不要轉, 輸入1->要翻轉)
;   3. 輸出轉換後的ascii圖片到console上面
;============================================================================

TITLE BMP_to_Ascii
INCLUDE Irvine32.inc
INCLUDE Macros.inc
main EQU start@0

; ================================= data ====================================
.data

; 讀取控制台資訊相關變數
consoleInfo		    CONSOLE_SCREEN_BUFFER_INFO <>
outputHandle		HANDLE 	0
consoleRowSize		DWORD 	?
consoleColumnSize	DWORD 	?
consoleTitle        BYTE    "BmpToAscii", 0

; 控制台視窗大小參數	   <左, 上, 右, 下>
windowRect 	SMALL_RECT <0, 0, 200, 200>

; 圖片相關變數
filename    BYTE    50 DUP(0)
fileHandle 	HANDLE 	?
fileType 	BYTE 	2 DUP(?), 0
fileSize 	DWORD 	?
dataOffset 	WORD 	?
ifFlip      BYTE    ?
imageWidth 	DWORD   ?
imageHeight DWORD   ?
imageSize 	DWORD   ?
buffer 		DWORD   ?
byteArray   BYTE    91000 DUP(?), 0  ; store the output
grayArray   BYTE    91000 DUP(?)     ; store the gray scale we compute

; 字串常數(總共用了哪些字元在轉換上面)
asciiArray BYTE " ,:;+*?%$#@", 0

.code
; ============================= main PROC ====================================
main PROC

    INVOKE GetStdHandle, STD_OUTPUT_HANDLE
    mov outputHandle, eax
    INVOKE GetConsoleScreenBufferInfo, outputHandle, ADDR consoleInfo

    movzx eax, consoleInfo.srWindow.Bottom
    movzx ebx, consoleInfo.srWindow.Top
    sub eax, ebx
    inc eax
    mov consoleRowSize, eax

    movzx eax, consoleInfo.srWindow.Right
    movzx ebx, consoleInfo.srWindow.Left
    sub eax, ebx
    mov consoleColumnSize, eax

    ; 設定控制台標題及視窗大小
    INVOKE SetConsoleTitle, ADDR consoleTitle
    INVOKE SetConsoleWindowInfo,
        outputHandle,
        TRUE,
        ADDR windowRect

    ; call display PROC 讀取並顯示圖像
    pushad
    CALL display
    popad
        exit
main ENDP

;============================= display PROC =================================

display PROC
    ;------------------------------------------------------
    ; 檔案讀取
    ; 接收：EDX 指向文件名
    ; 返回：EAX 為有效的文件
    ; 若無法成功開啟檔案，擲回 INVALID_HANDLE_VALUE 到 EAX
    ;------------------------------------------------------

    ; Open the file according to input file name.

    mWrite "Enter an input file name (picture/AnyFileName.bmp): "
    call Crlf
    mov edx, OFFSET filename
    mov ecx, SIZEOF filename
    call ReadString

    ; 選擇要不要翻轉，並將結果儲存到ifFlip
    mov eax, 0
    mWrite "Do you want to rotate the image?(0 for No / 1 for Yes)"
    call Crlf
    call ReadChar
    mov ifFlip, al

    mov edx, OFFSET filename
    call OpenInputFile
    cmp eax, INVALID_HANDLE_VALUE
    jne file_ok
    
    ; if file cannot open
    file_error:
        mWrite <"ERROR: Failed to open the image!", 10, 0>
        mWrite <"Please use 300*300 .bmp image!", 10, 0>
        jmp quit
    ; if file can open
    file_ok:
        mov fileHandle, eax

;+-------------------------------------------------------------------------
; ReadFromFile	Reads an input file into a buffer.
; 讀取資料: (參數) EAX = FileHandle
;                  ECX = 讀取位元組數量 maximum number of bytes to read
;                  EDX = 緩衝區 offset of the input buffer
;           (回傳) EAX = 讀取位元組數量，錯誤則擲回錯誤代碼
; If CF = 0, EAX contains the number of bytes read. 
; If CF = 1, EAX contains a system error code.
; 	     Call WriteWindowsMsg to get a text representation of the error.
;+-------------------------------------------------------------------------

    ; 讀取檔案格式
    mov eax, fileHandle
    mov ecx, 2
    mov edx, OFFSET fileType
    call ReadFromFile

    ; 讀取檔案大小
    mov eax, fileHandle
    mov ecx, 4
    mov edx, OFFSET fileSize
    call ReadFromFile

;--------------------------------------------------------------------------------------
; SetFilePointer
; SetFilePointer PROTO,
;    fileHandle:DWORD,       ; file handle
;    nDistanceLo:SDWORD,     ; bytes to move pointer
;    pDistanceHi:PTR SDWORD, ; ptr to bytes to move, high
;    moveMethod:DWORD        ; starting point
; Returns: 
; 	(SDWORD) EAX = Signed low 32 bits of the new file pointer.
; 	If pDistanceHi is not null, it contains the high 32 bits of the 64-bit new position.
; 	If EAX=-1, check for failure, see above.
; Starting point for the move:
;   FILE_BEGIN - zero (beginning of file).
; 	FILE_CURRENT - from current position.
; 	FILE_END - from current end-of-file.
; ---------------------------------------------------------------------------------------

    ; 增加 4 Bytes 偏移量
    INVOKE SetFilePointer, fileHandle, 4, 0, FILE_CURRENT

    ; 讀取資料偏移位元組數
    mov eax, fileHandle
    mov ecx, 1
    mov edx, OFFSET dataOffset
    call ReadFromFile

    ; 增加 7 Bytes 偏移量
    INVOKE SetFilePointer, fileHandle, 7, 0, FILE_CURRENT

    ; 讀取圖片寬度
    mov eax, fileHandle
    mov ecx, 4
    mov edx, OFFSET imageWidth
    call ReadFromFile

    ; 讀取圖片高度
    mov eax, fileHandle
    mov ecx, 4
    mov edx, OFFSET imageHeight
    call ReadFromFile

    ; 計算圖片像素數量 imageSize = imageWidth * imageHeight
    mov eax, imageWidth
    mov ebx, imageHeight
    mul ebx
    mov imageSize, eax

    ; 增加 {dataOffset} Bytes 偏移量(偏移到讀取色彩資料的位置)
    INVOKE SetFilePointer,fileHandle, dataOffset, 0, FILE_BEGIN

    ; 讀取色彩資料
    ; 為了讓資料逆向儲存 (從陣列尾開始存)
    ; 因此將 Index(ESI) 改為 imageSize + imageHeight (換行) - 1
    mov eax, imageSize
    add eax, imageHeight
    dec eax
    mov esi, eax
    mov ecx, imageSize

    loop_read_bytes:
        ; 字串分行切換
        ; 插入換行位置公式: (imageSize + imageHeight - 1 - ESI) % (imageWidth + 1) == 0
        push ecx
        mov edx, 0
        mov eax, imageSize
        add eax, imageHeight
        dec eax
        sub eax, esi
        mov ecx, imageWidth
        inc ecx
        div ecx
        cmp edx, 0
        jne continue_read

        add_newline:
            mov [byteArray + esi], 10
            dec esi
        continue_read:
            pop ecx

        ; 灰階化: 將三個顏色加總再除以 3
        ; EDI 用來暫時儲存 RGB 3 個值的合
        push ecx
        mov edi, 0
        mov ecx, 3

        lp_read_rgb:
            push ecx
            ; 讀取 RGB 三色值
            mov eax, fileHandle
            mov ecx, 1
            mov edx, OFFSET buffer
            call ReadFromFile
            ; 加總三色值，待之後灰階化
            add edi, buffer
            pop ecx
        loop lp_read_rgb

        ; 進行灰階化並儲存到 byteArray
        mov edx, 0
        mov eax, edi

        ; 這裡因為灰階化而除以 3，又因正規化除以 25
        ; 結果儲存在 EAX
        mov ecx, 75
        div ecx
        pop ecx
        mov [grayArray + ecx], al

        ; 轉換成字元並儲存 (原圖)
        mov dl, [asciiArray + eax]
        mov [byteArray + esi], dl

        dec esi
        dec ecx
        cmp ecx, 0
    jne loop_read_bytes

    ; 關閉檔案
    mov eax, fileHandle
    call CloseFile

    ; 決定要不要flip
    ; 要flip的話直接跳到輸出畫面
    mov al, 0
    mov al, ifFlip
    cmp al, 30h
    jne output_image

    ; 左右鏡像翻轉
    ; 對每列做 [ESI] 與 [EDI] 互換，ESI 起始值為 0
    horizontal_flip_Image:
        mov esi, 0
        mov ecx, imageHeight

        loop_mirror:
            push ecx

            ; 每列 EDI 起始值為 ESI + imageWidth - 1
            mov edi, esi
            add edi, imageWidth
            dec edi

            ; 迴圈數設定 imageWidth / 2
            mov edx, 0
            mov eax, imageWidth
            mov ecx, 2
            div ecx
            mov ecx, eax
            push eax

            lp_reverse:
                mov al, [byteArray + esi]
                mov bl, [byteArray + edi]
                mov [byteArray + esi], bl
                mov [byteArray + edi], al
                inc esi
                dec edi
            loop lp_reverse

            pop eax
            add esi, eax
            inc esi
            pop ecx
        loop loop_mirror

    ; 輸出畫面
    output_image:
        mov edx, OFFSET byteArray
        call WriteString
        call WaitMsg
    quit:
        ret
display ENDP

END main