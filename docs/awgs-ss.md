# The AppleWorks GS spreadsheet file (type $51, aux type $8010)

As far as `src/awgs.s` needs it: worked out from files made for this with
AppleWorks GS 1.1, not from Apple's or Claris's papers. Numbers are little-endian.

1. A header and the program's variables, up to $162, then a long.
2. A word *n* (0 or $2C0) and *n* bytes: the columns' widths, one byte each, in
   quarters of the dots; 0 is the usual width. **Not verified:** that the first
   byte is not used (the columns count from 1).
3. A long; words: rows, columns; a long: the size of the cells, with these 8 bytes.
4. The cells: words row and column (from 1), length, flags, flags 2; the value, a
   counted string (a number: length 10 and a SANE extended); then the formula.

| Flag | |
|---|---|
| $0001, $0002 | right, centred |
| $0004, $0008 | underlined, bold |
| $0010 + $0020; $0020 | error; not available |
| $0040, $0080 | fixed, scientific |
| $0100, $0200 | negative numbers in parentheses, in red |
| $0400, $0800, $1000 | dollars, commas, per cent |
| $2000 | the value is a number |
| $4000 | the formula is in tokens (or it is the text that was typed) |

Flags 2, bits 0-3: how many decimals. In a formula a cell is 5 bytes: flags
($01 a row below, $02 fixed row, $04 a column to the right, $08 fixed column,
$80 the first of a range), a word for the row and one for the column (how far, or which).

These functions become Excel's own; the others keep their last value and are
counted in the last message: those that look up, those of dates, `Rate`, `Term`,
`Frac`, `Position`, `String`, `Random`, `Alert`. `Mod` of a negative number stays
a formula, but Excel gives it the sign of the divisor when it calculates again.
