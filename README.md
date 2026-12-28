# AWGS Convert

A new desk accessory for the Apple IIgs (GS/OS, System 5.0.4 or later) that converts the
files of MS-DOS programs, of Office and OpenDocument, of AppleWorks and of AppleWorks GS
into one another. In English and Italian. ([Leggimi in italiano](LEGGIMI.md))

| It reads | It makes |
|---|---|
| **Texts:** DOS (code pages 850 and 437), Windows, GS/OS and Teach, WordStar 3 to 7, WordPerfect 4, 5 and for the IIgs, RTF, **Word (.doc, .docx)**, **OpenDocument (.odt)**, AppleWorks, AppleWorks GS, MouseWrite | **Word (.doc, .docx)**, **OpenDocument (.odt)**, RTF, DOS and Windows text, WordPerfect 4.2, Teach, GS/OS text, AppleWorks, **AppleWorks GS**, WordPerfect for the IIgs |
| **Tables:** dBASE and FoxPro (DBF), Lotus 1-2-3 (WKS, WK1), CSV, DIF, VisiCalc, **Excel (.xls, .xlsx)**, **OpenDocument (.ods)**, AppleWorks data base and spreadsheet, AppleWorks GS spreadsheet, MouseCalc | **Excel (.xls, .xlsx)**, **OpenDocument (.ods)**, **AppleWorks GS spreadsheet**, CSV with commas or semicolons, DIF, AppleWorks spreadsheet and data base, MouseCalc |

## Installing it

Copy `AWGS.Convert` into `System/Desk.Accs` of the startup disk and restart: it
is in the Apple menu of every desktop program with a 640-dot screen, AppleWorks
GS too. Less than 1 KB stays in memory; the converter (64 KB) is loaded when it is
opened and leaves when it ends, so the startup disk must be there. Other parts
(64 KB each, one at a time) come and go only for Word and Excel files, OpenDocument,
AppleWorks GS spreadsheets, DIF, VisiCalc and MouseCalc; .docx, .xlsx, .odt and .ods also
need 128 KB for reading. While it is open, the program's menus wait. The Help
button says how it works, and whose work it comes from.

## What passes

- Word: bold, italics, underline, superscript, subscript, tabs, new pages. Not:
  fonts, sizes, pictures, headers, footers, notes.
- Excel: texts, numbers with their format, dates, column widths, and the formulas
  of Lotus and AppleWorks GS that Excel has too. The others become their last
  value, and the last message counts them. The formulas of AppleWorks (8 bit) become values.
- From Word 97: the same styles, also when they come from a named style; tables as lines with tabs. Left
  out: notes, headers, pictures, deleted text. Up to 8 MB. Word 6/95 files are not read.
- To an AppleWorks GS spreadsheet: the first sheet that can be seen (the cells of the others are
  counted in the last message), up to 9999 rows, texts up to 250 characters,
  dates as texts (2026-12-27), and the formulas that AppleWorks GS has too. A formula that would
  give another result there becomes its last value: one that makes a text out of a number,
  that calculates with a date or looks for a division by zero (`ISERROR(A1/B1)`),
  or that includes its own cell. `ROUND` can differ in the last digit of a half.
- An AppleWorks GS data base is not read or made: save it as text first.
- Characters pass through the IIgs's own set; what is not in it becomes `?` and is counted.
- A Word or Excel 97 file made here can be up to 7 MB.
- .xlsx and .ods: the first sheet that can be seen, up to 16383 rows and 255 columns, texts up to 250 characters,
  formulas (relative, fixed, ranges, shared ones; not those that look at other sheets or use names), looks of the
  numbers, dates, widths, bold, alignment. A date with its time becomes a text. Not: colours, borders, charts.
- .docx and .odt: as Word 97. The files made here are not compressed: bigger, but written much sooner.
  Each file inside is checked with its CRC: a damaged one is refused. Files with a password are not read.
- DIF has only values, in ASCII (`Citta'`), and no formulas or widths.
- VisiCalc files (/SS) have formulas but not their results. Excel and OpenDocument programs calculate them when the
  file is opened; AppleWorks GS does not, and the program says so: Select All, Copy and Paste there calculate them.
- MouseCalc: 62 columns and 254 rows; its functions become the same ones of the others, dates become texts.
- MouseWrite is only read: the program was not there to try a file made here. Its lines become paragraphs again.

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
a separate model in Python (`tests/model.py`), Excel files through xlrd, AppleWorks GS
spreadsheets with `tests/gss.py`, .docx, .odt, .xlsx and .ods with `tests/modern.py`; damaged files must be refused. Real Word and Excel files put in `WORK/office` are converted too:
this was done with 9 workbooks and 7 documents, not in this repository; the formats of 1.2 were compared with LibreOffice too, and
tried with the files of RetroCalc, RetroDB and MouseCalc (6502retro).
The sheets were opened in AppleWorks GS, that calculated them again to compare the values.
Tested on a real Apple IIgs, ROM 03, with real Office 97 documents; the files made here were opened in Microsoft Office too, besides
LibreOffice, antiword and xlrd. In the emulators: GSSquared, ROM 03, System 5.0.4 and 6.0.4, from the Finder and inside
AppleWorks GS 1.1 in Italian (on 5.0.4); KEGS, ROM 01, System 6.0.1 and 6.0.4, from the Finder.

**Not tested:** the messages for a 320-dot screen and for too little memory, a real Apple IIgs with ROM 01, other programs, MouseCalc itself (its files were read back by the converter of 6502retro), a real document of MouseWrite or VisiCalc, a sheet whose cells depend on each other in a circle (AppleWorks GS
would not open it), files saved by the DOS programs: the
test files are made by `tests/samples.py` after the formats' descriptions.

## Where it comes from

The conversion engine is the one of GS Transporter Tools, in
[pct-tools](https://github.com/Micheledipaola/pct-tools); new are the writers of
Word 97 and Excel 97, after Microsoft's open specifications
([MS-CFB], [MS-DOC], [MS-XLS]), and the reader of [AppleWorks GS
spreadsheets](docs/awgs-ss.md), the writer of those, and the readers of Word 97 and Excel 97. 

### Credits

| | |
|---|---|
| [pct-tools](https://github.com/Micheledipaola/pct-tools) (GS Transporter Tools), Michele Di Paola | the conversion engine |
| [A2Works and A2Convert](https://github.com/mac512cl/A2Works), José Ricci | the idea of Office 97 on the Apple II; no code is used |
| [brejouxworks](https://github.com/antoinevignau/brejouxworks), Antoine Vignau | the source of AppleWorks GS, rebuilt; no code is used |
| [RetroCalc](https://github.com/6502retro/retrocalc), [MouseCalc 2.0](https://github.com/6502retro/mousecalc-2.0-for-apple-), [MouseWrite](https://github.com/6502retro/mousewrite) and the others, Jonathan Adar (6502Retro) | what MouseCalc's and MouseWrite's files are like, and the idea of OpenDocument on the Apple II; no code is used, only the start of an empty MouseCalc sheet, from [RetroInv](https://github.com/6502retro/retroinv-for-apple-ii) (MIT License, (C) 2026 Jonathan Adar) |
| [Merlin 32](https://github.com/apple2accumulator/merlin32), Brutal Deluxe Software and Bill Chatfield | the assembler |
| [GSSquared](https://github.com/jawaidbazyar2/gssquared), Jawaid Bazyar | the emulator for the tests |

The diamond with the hand in the icon is the one of AppleWorks GS, by Claris;
the name and the drawing belong to their owners.

MIT License - (C) 2026 Michele Di Paola
