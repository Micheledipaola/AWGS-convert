# AWGS Convert - the text of the program, in English. For another language copy
# this file to strings_xx.py, translate it, and: ./build.sh xx
# \r ends a line. Alerts: "size|text|button|button": the first digit is how
# wide (7 to 9), the second the icon (2 stop, 3 note, 4 caution); ^ is the
# default button, #0 is "OK" in the System's language; *0 *1 *2 *3 are filled
# in by the program.
S = {
 'version':     "1.0",
 'short':       "AWGS Convert",
 'long':        "AWGS Convert 1.0 (C) 2026 Michele Di Paola",
 # menus
 'm_apple':     "@",
 'i_about':     "About AWGS Convert...",
 'm_file':      " File ",
 'i_conv':      "Convert...",
 'k_conv':      "Oo",
 'i_close':     "Close",
 'i_quit':      "Quit",
 'm_edit':      " Edit ",
 'i_undo':      "Undo",
 'i_cut':       "Cut",
 'i_copy':      "Copy",
 'i_paste':     "Paste",
 'i_clear':     "Clear",
 'a_about':     "93|AWGS Convert 1.0\r"
                "From MS-DOS, AppleWorks and AppleWorks GS files to Word 97, Excel 97, RTF and CSV\r\r"
                "(C) 2026 Michele Di Paola - MIT License\r"
                "github.com/Micheledipaola/AWGS-convert|^#0",
 # the window
 'w_conv':      "  Convert  ",
 's_name':      "AWGS Convert",
 's_conv':      "MS-DOS files\rto Office 97",
 'title_w':     80,             # how wide the titles of the menus are
 'l_cvfile':    "File:",
 'l_cvfrom':    "It is:",
 'l_cvto':      "Make:",
 'v_cvfrom':    ["DOS text (code page 850)", "DOS text (437, American)",
                 "WordStar 3 or 4 document", "WordStar 5 to 7 document",
                 "WordPerfect 4 (DOS) or IIgs", "WordPerfect 5 (DOS)", "RTF (Word)",
                 "dBASE or FoxPro (DBF)", "Lotus 1-2-3 (WKS, WK1)", "CSV table",
                 "Windows text", "GS/OS text or Teach", "AppleWorks word processor",
                 "AppleWorks GS word processor", "AppleWorks data base",
                 "AppleWorks spreadsheet", "AppleWorks GS spreadsheet"],
 'v_cvto':      ["Word 97 document", "RTF (Word)", "DOS text (code page 850)",
                 "DOS text (437, American)", "Windows text", "WordPerfect 4.2 (DOS)",
                 "Teach document", "GS/OS text", "AppleWorks word processor",
                 "AppleWorks GS word processor", "WordPerfect for the IIgs"],
 'v_cvtab':     ["Excel 97 workbook", "CSV with commas (1.5)", "CSV with semicolons (1,5)",
                 "AppleWorks spreadsheet", "AppleWorks data base"],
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
 'a_cvbad':     "72|This is not an AppleWorks file, or it is damaged.|^#0",
 'a_cvsame':    "72|The new file needs another name, or another folder: the original is not changed.|^#0",
 'a_cvdone':    "73|*0 is ready.|^#0",
 'a_cvloss':    "73|*0 is ready.\r\rCharacters that do not exist there: *1. A question mark is in their place.|^#0",
 'a_cvnot':     "72|This is a file of this kind: *0. It cannot be converted.|^#0",
 'a_cvtab':     "83|*0 is ready.\r\rCells cut or left out: *1. Formulas that became values: *2. Characters that became a question mark: *3.|^#0",
 'a_cvmany':    "72|AppleWorks GS holds 5400 paragraphs at most in a document made here, and this text has more.|^#0",
 'a_cvbig':     "72|The new file would be too big: a Word or Excel file made here can be 7 MB at most.|^#0",
 # the ends of the new files' names, in the order of cvto (src/convert.s)
 'ext':         [".TEACH", ".TEXT", ".AW", ".TXT", ".TXT", ".TXT", ".SS", ".DB", ".CSV", ".CSV",
                 ".RTF", ".AWGS", ".WP", ".WP", ".DOC", ".XLS"],
 # files that are known but not read
 'kinds':       ["WordPerfect 6 or later, or with a password", "Quattro Pro or Symphony", "Word (DOS)",
                 "Word or Excel (Windows)", "ZIP", "AppleWorks GS data base (save it as text first)",
                 "AppleWorks GS page layout or drawing"],
 # words that go into the new files
 'x_field':     "Field ",       # an AppleWorks data base without names (ASCII)
 'x_sheet':     "Sheet1",       # the sheet of an Excel workbook
 'x_paper':     "Letter",       # the page of a Word document: A... is A4
 'x_na':        "NA",           # a number that is not available
 'x_err':       "ERR",          # a formula with an error
}
