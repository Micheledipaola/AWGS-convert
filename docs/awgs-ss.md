# The AppleWorks GS spreadsheet file (type $51, aux type $8010)

As far as `src/awgs.s` (reading) and `src/gsswr.s` (writing) need it: worked out from files made for this with
AppleWorks GS 1.1, not from Apple's or Claris's papers. Numbers are little-endian.

1. A header and the program's variables, up to $162, then a long.
2. A word *n* (0 or $2C0) and *n* bytes: the columns' widths, one byte each, in
   quarters of the dots; 0 is the usual width. The first byte is not used (the columns count from 1).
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

## Writing one

Found by opening files made here in AppleWorks GS 1.1:

- $11C has a long: the size of the cells (3., with its 8 bytes) + *n* + $50. If it is wrong,
  AppleWorks GS never ends opening the file. $150 and $152: rows and columns again.
- The pointers in the header can be zero. 9999 rows at most.
- A cell's length is always odd: a zero is added.
- A formula: a word, where the code is; a word, where the constants are; the
  cells it uses (5 bytes each); the constants; the code; a zero. Both words count
  from the first one. The code is infix, as it is typed.

| Code | |
|---|---|
| $01 *word* | a cell: where it is, from the start of the formula |
| $05 *word* | a range: two cells, the first has $80 in its flags |
| $02 *word* | a number: where it is, from the start of the constants: a SANE extended and, as a counted string, how it was typed |
| $09 *word* | a text: a counted string among the constants |
| $03, $04 | ( and ) |
| $61, $64, $65, $67, $69 | ^ * + - / |
| $66, $68, $6B, $6C, $6D, $6E | = <> > >= <= < |
| $6A | minus, for one operand: it is stronger than ^ |
| $5E | the second operand of the last operator is over |
| $08 to $4A | the functions, in the order of `tests/gss.py`; $07 a comma, $5D the end. `If` has $08 *word* for a comma: how far the next one, or the end, is |

- Nothing is calculated when a file is opened, but a formula that includes its own cell
  makes it hang, and one on a whole column (9999 rows) takes more than a minute.
- 1/0 is infinite, not an error. `Concat` leaves out the numbers.
