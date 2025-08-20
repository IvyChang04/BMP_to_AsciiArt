# BMP → ASCII (MASM / Irvine32)

Turn any 24-bit `.bmp` image into console ASCII art, with an optional left–right mirror flip.

## Authors & attribution

-   Ivy Chang — coding, testing/debugging, written report
-   羅孟妍 — coding, testing/debugging, slides

## Features

-   Reads a `.bmp` file, converts pixels to grayscale, maps them to an 11-character ASCII palette:  
    `␠ ,:;+*?%$#@` (lighter → darker).
-   Optional horizontal mirror (flip).
-   Renders directly to the console.

## Requirements

-   Windows + MASM (ML) toolchain
-   Kip Irvine’s support library (`Irvine32.inc`, `Irvine32.lib`) and `Macros.inc` in your include/lib paths.

## Build (example commands)

> Adjust include/lib paths for your Irvine32 setup.

```bat
ml /c /coff BmpToAscii.asm
link /SUBSYSTEM:CONSOLE /LIBPATH:"C:\Irvine\Library" BmpToAscii.obj Irvine32.lib
```

## Run

```text
BmpToAscii.exe
```

You’ll be prompted for:

1. **Input path** like `picture/AnyFileName.bmp`.
2. **Flip option**: `0` = no flip, `1` = flip. (Input is read via `ReadChar` so the `0/1` itself doesn’t echo.)

### Input constraints

-   **Place images in** `./picture/` and pass paths like `picture/test.bmp`.
-   **Width must be a multiple of 4** and **size ≤ 300×300 px** (console width/legibility).
-   Tip: set a console bitmap font; the report suggests “點陣字形”, size about **3×5** for nicer output.

## How it works (high level)

1. **Read BMP headers** to get width/height, compute `imageSize = width * height`, then seek to the pixel data using `dataOffset`.
2. **Scan pixels** and insert a newline after each row using  
   `(imageSize + imageHeight - 1 - ESI) % (imageWidth + 1) == 0`.
3. **Grayscale** each pixel as `(R + G + B) / 3`, then **normalize** to an index by dividing by **25** (implemented as divide by **75** after summing 3 bytes), and use that to pick a char from the ASCII palette.
4. **Optional flip** swaps each line’s head/tail to mirror the image.
5. **Write** the assembled ASCII buffer to the console.

## Project layout

```
.
├─ BmpToAscii.asm         # main MASM source (Irvine32)
├─ picture/               # put your .bmp images here
└─ README.md              # this file
```

Key globals and buffers (`byteArray` for ASCII output, `grayArray` for grayscale) are sized for typical ≤300×300 inputs.

## ASCII palette

The 11 characters from light → dark:

```
[space] , : ; + * ? % $ # @
```

Defined in `asciiArray` in the source.

## Demos

Original picture

![160.bmp](./picture/160.bmp)

Ascii art with flip on

![160.bmp-flip](./picture/160-flip-demo.png)

Ascii art without flip on

![160.bmp-wo-flip](./picture/160wo-flip-demo.png)

## Notes / tips

-   If the program can’t open the file, it prints an error and reminds you to use a ≤300×300 `.bmp`.
-   For clearer results, keep images small and high-contrast; console fonts vary.

## License

MIT License
