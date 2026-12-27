# AWGS Convert

A new desk accessory for the Apple IIgs (GS/OS, System 5.0.4 or later) that converts the
files of MS-DOS programs, of AppleWorks and of AppleWorks GS, and writes Word 97
and Excel 97 files too. In English and Italian. ([Leggimi in italiano](LEGGIMI.md))

| It reads | It makes |
|---|---|
| **Texts:** DOS (code pages 850 and 437), Windows, GS/OS and Teach, WordStar 3 to 7, WordPerfect 4, 5 and for the IIgs, RTF, AppleWorks, AppleWorks GS | **Word 97 (.doc)**, RTF, DOS and Windows text, WordPerfect 4.2, Teach, GS/OS text, AppleWorks, AppleWorks GS, WordPerfect for the IIgs |
| **Tables:** dBASE and FoxPro (DBF), Lotus 1-2-3 (WKS, WK1), CSV, AppleWorks data base and spreadsheet, AppleWorks GS spreadsheet | **Excel 97 (.xls)**, CSV with commas or semicolons, AppleWorks spreadsheet and data base |

## Installing it

Copy `AWGS.Convert` into `System/Desk.Accs` of the startup disk and restart: it
is in the Apple menu of every desktop program with a 640-dot screen, AppleWorks
GS too. Less than 1 KB stays in memory; the converter (64 KB) is loaded when it is
opened and leaves when it ends, so the startup disk must be there. While it is
open, the program's menus wait.

## What passes

- Word: bold, italics, underline, superscript, subscript, tabs, new pages. Not:
  fonts, sizes, pictures, headers, footers, notes.
- Excel: texts, numbers with their format, dates, column widths, and the formulas
  of Lotus and AppleWorks GS that Excel has too. The others become their last
  value, and the last message counts them. The formulas of AppleWorks (8 bit) become values.
- An AppleWorks GS data base is not read: save it as text first.
- Characters pass through the IIgs's own set; what is not in it becomes `?` and is counted.
- A Word or Excel file made here can be up to 7 MB.

## Translating it

Every text is in the resource fork, made from one file: copy
`res/strings_en.py` as `res/strings_xx.py`, translate it, `./build.sh xx`. No
code changes. The end of the names, the name of the sheet and the page size
(`x_paper`: A4 or Letter) are there too.

## Building it

Python 3 and [Merlin 32](https://github.com/apple2accumulator/merlin32):

    ./build.sh en && ./build.sh it
    python3 tools/mkdisk.py AWGS.CONVERT.po         # the 800K disk

## Tests

`tests/run.py` makes disks with a small program (`src/test.s`) in which the same converter does by
itself what a list says, and compares the results: Word files byte for byte with
a separate model in Python (`tests/model.py`), Excel files through xlrd.
Tested in GSSquared, ROM 03, System 5.0.4 and 6.0.4: from the Finder, and inside AppleWorks GS 1.1 in Italian (on 5.0.4).

**Not tested:** the messages for a 320-dot screen and for too little memory, a real Apple IIgs, ROM 01, other programs, Word 97 and Excel 97 themselves (the files were opened in
LibreOffice, antiword and xlrd), files saved by the DOS programs: the
test files are made by `tests/samples.py` after the formats' descriptions.

## Where it comes from

The conversion engine is the one of GS Transporter Tools, in
[pct-tools](https://github.com/Micheledipaola/pct-tools); new are the writers of
Word 97 and Excel 97, after Microsoft's open specifications
([MS-CFB], [MS-DOC], [MS-XLS]), and the reader of [AppleWorks GS
spreadsheets](docs/awgs-ss.md). The idea of Office 97 on the IIgs is of
[A2Works](https://github.com/mac512cl/A2Works), of which no code is used.
The diamond with the hand in the icon is the one of AppleWorks GS, by Claris;
the name and the drawing belong to their owners.

MIT License - (C) 2026 Michele Di Paola
