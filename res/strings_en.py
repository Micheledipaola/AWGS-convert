# AWGS Convert - the text of the program, in English. For another language copy
# this file to strings_xx.py, translate it, and: ./build.sh xx
# \r ends a line. Alerts: "size|text|button|button": the first digit is how
# wide (7 to 9), the second the icon (2 stop, 3 note, 4 caution); ^ is the
# default button, #0 is "OK" in the System's language; *0 *1 *2 *3 are filled
# in by the program.
S = {
 'version':     "1.2",
 'short':       "AWGS Convert",
 'long':        "AWGS Convert 1.2 (C) 2026 Michele Di Paola",
 # menus
 'a_ndmem':     "72|AWGS Convert cannot open: there is not enough memory, or its file is not where it was.|^#0",
 'a_nd640':     "42|AWGS Convert needs a program with a 640-dot screen.|^#0",
 'w_conv':      "  Convert  ",
 's_name':      "AWGS Convert 1.2",
 's_conv':      "MS-DOS, Office,\rOpenDocument,\rAppleWorks GS",
 's_copy':      "(C) 2026\rMichele Di Paola",
 'title_w':     80,             # how wide the titles of the menus are
 'l_cvfile':    "File:",
 'l_cvfrom':    "It is:",
 'l_cvto':      "Make:",
 'v_cvfrom':    ["Word 97 document", "Word document (DOCX)",
                 "OpenDocument text (ODT)", "RTF (Word)",
                 "DOS text (code page 850)", "DOS text (437, American)",
                 "WordStar 3 or 4 document", "WordStar 5 to 7 document",
                 "WordPerfect 4 (DOS) or IIgs", "WordPerfect 5 (DOS)",
                 "Windows text", "GS/OS text or Teach",
                 "AppleWorks word processor", "AppleWorks GS word processor",
                 "MouseWrite document", "Excel 97 workbook",
                 "Excel workbook (XLSX)", "OpenDocument spreadsheet (ODS)",
                 "CSV table", "dBASE or FoxPro (DBF)",
                 "Lotus 1-2-3 (WKS, WK1)", "DIF table",
                 "VisiCalc spreadsheet", "AppleWorks data base",
                 "AppleWorks spreadsheet", "AppleWorks GS spreadsheet",
                 "MouseCalc spreadsheet"],
 'v_cvto':      ["Word 97 document", "Word document (DOCX)",
                 "OpenDocument text (ODT)", "RTF (Word)",
                 "DOS text (code page 850)", "DOS text (437, American)",
                 "Windows text", "WordPerfect 4.2 (DOS)",
                 "Teach document", "GS/OS text",
                 "AppleWorks word processor", "AppleWorks GS word processor",
                 "WordPerfect for the IIgs"],
 'v_cvtab':     ["Excel 97 workbook", "Excel workbook (XLSX)",
                 "OpenDocument spreadsheet (ODS)", "AppleWorks GS spreadsheet",
                 "CSV with commas (1.5)", "CSV with semicolons (1,5)",
                 "DIF table", "AppleWorks spreadsheet",
                 "AppleWorks data base", "MouseCalc spreadsheet"],
 'c_cvjoin':    "Join the lines of each paragraph",
 'c_cvhdr':     "The first row has the names of the fields",
 's_cvnote':    "Bold, italics, underline are kept if the new format has them.\rThe original file is not changed.",
 's_cvcp':      "850 and 437 are much alike and cannot always be told apart:\rif lines or symbols come out wrong, try the other one.",
 's_cvntab':    "Formulas stay formulas where the new format has the same\rones, the others become their values. The original file is\rnot changed.",
 'b_cancel':    "Cancel",
 'b_cvgo':      "Convert...",
 # Standard File
 'p_cvin':      "The file to convert:",
 'p_cvout':     "Save the new file as:",
 # alerts
 'a_cverr':     "72|The file could not be converted: GS/OS error $*0. Nothing was kept.|^#0",
 'a_cvbin':     "72|This does not look like a text or a table. It cannot be converted.|^#0",
 'a_cvbad':     "72|The file is damaged, or it is not of the kind chosen.|^#0",
 'a_cvsame':    "72|The new file needs another name, or another folder: the original is not changed.|^#0",
 'a_cvdone':    "73|*0 is ready.|^#0",
 'a_cvloss':    "73|*0 is ready.\r\rCharacters that do not exist there: *1. A question mark is in their place.|^#0",
 'a_cvnot':     "72|This is a file of this kind: *0. It cannot be converted.|^#0",
 'a_cvtab':     "83|*0 is ready.\r\rCells cut or left out: *1. Formulas that became values: *2. Characters that became a question mark: *3.|^#0",
 'a_cvmany':    "72|AppleWorks GS holds 5400 paragraphs at most in a document made here, and this text has more.|^#0",
 'a_cvbig':     "72|The new file would be too big: a Word or Excel file made here can be 7 MB at most.|^#0",
 'a_cvkind':    "72|The file is of this kind already: choose another one to make.|^#0",
 'a_cvcalc':    "83|The file has formulas without their results: they show 0 until AppleWorks GS calculates them.\r\rOpen the sheet, then choose Select All, Copy and Paste.|^#0",
 # the help
 'b_help':      "Help",
 'help_w':      70,             # how wide its button is
 'b_ok':        "OK",
 'w_help':      "  Help  ",
 's_help1':     "How it works",
 's_help':      "Choose a file, check what it is, choose what to make, then the new file's name\r"
                "and folder. The original file is never changed.\r"
                "Office, OpenDocument, Lotus and MouseCalc sheets become AppleWorks GS\r"
                "spreadsheets; Word, ODT, RTF and DOS texts become its documents. And back.\r"
                "An AppleWorks GS data base must be saved as text first.",
 's_cred1':     "Credits",
 's_cred':      "GS Transporter Tools (pct-tools), Michele Di Paola: the conversion engine\r"
                "A2Works and A2Convert, José Ricci: the idea of Office 97 on the Apple II\r"
                "RetroCalc, MouseCalc 2.0, MouseWrite..., Jonathan Adar (6502Retro): the\r"
                "formats of MouseCalc and MouseWrite, and OpenDocument on the Apple II\r"
                "brejouxworks, Antoine Vignau: the source of AppleWorks GS, rebuilt\r"
                "Merlin 32, Brutal Deluxe Software and Bill Chatfield: the assembler\r"
                "GSSquared, Jawaid Bazyar: the emulator for the tests",
 # the ends of the new files' names, in the order of cvto (src/convert.s)
 'ext':         [".TEACH", ".TEXT", ".AW", ".TXT", ".TXT", ".TXT", ".SS", ".DB", ".CSV", ".CSV",
                 ".RTF", ".AWGS", ".WP", ".WP", ".DOC", ".XLS", ".AWGS", ".DOCX", ".ODT",
                 ".XLSX", ".ODS", ".DIF", ".MC"],
 # files that are known but not read
 'kinds':       ["WordPerfect 6 or later, or with a password", "Quattro Pro or Symphony", "Word (DOS)",
                 "Word 6/95 or Excel 5/95, or with a password", "ZIP", "AppleWorks GS data base (save it as text first)",
                 "AppleWorks GS page layout or drawing"],
 # words that go into the new files
 'x_field':     "Field ",       # an AppleWorks data base without names (ASCII)
 'x_sheet':     "Sheet1",       # the sheet of an Excel workbook
 'x_paper':     "Letter",       # the page of a Word document: A... is A4
 'x_na':        "NA",           # a number that is not available
 'x_err':       "ERR",          # a formula with an error
}
