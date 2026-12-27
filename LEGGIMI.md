# AWGS Convert

Un accessorio di scrivania (NDA) per Apple IIgs (GS/OS, System 5.0.4 o successivo) che converte i
file dei programmi MS-DOS, di AppleWorks e di AppleWorks GS, e scrive anche file
Word 97 ed Excel 97. In inglese e in italiano. ([English](README.md))

| Legge | Crea |
|---|---|
| **Testi:** DOS (code page 850 e 437), Windows, GS/OS e Teach, WordStar da 3 a 7, WordPerfect 4, 5 e per IIgs, RTF, AppleWorks, AppleWorks GS | **Word 97 (.doc)**, RTF, testo DOS e Windows, WordPerfect 4.2, Teach, testo GS/OS, AppleWorks, AppleWorks GS, WordPerfect per IIgs |
| **Tabelle:** dBASE e FoxPro (DBF), Lotus 1-2-3 (WKS, WK1), CSV, database e foglio di AppleWorks, foglio di AppleWorks GS | **Excel 97 (.xls)**, CSV con virgole o punto e virgola, foglio e database di AppleWorks |

## Installazione

Copia `AWGS.Convert` in `System/Desk.Accs` del disco di avvio e riavvia: lo trovi
nel menu Mela di ogni programma con le finestre e lo schermo a 640 punti, anche
AppleWorks GS. In memoria resta meno di 1 KB; il convertitore (64 KB) viene
caricato quando lo apri e se ne va quando finisce, quindi il disco di avvio deve
essere inserito. Mentre è aperto, i menu del programma aspettano.

## Che cosa passa

- Word: neretto, corsivo, sottolineato, apice, pedice, tabulazioni, salti di
  pagina. Non passano font, corpi, figure, intestazioni, piè di pagina e note.
- Excel: testi, numeri con il loro formato, date, larghezza delle colonne e le
  formule di Lotus e di AppleWorks GS che esistono anche in Excel. Le altre
  diventano il loro ultimo valore, e il messaggio finale le conta. Le formule di
  AppleWorks (8 bit) diventano valori.
- I database di AppleWorks GS non vengono letti: prima registrali come testo.
- I caratteri passano per quelli del IIgs: chi non c'è diventa `?` e viene contato.
- Un file Word o Excel creato qui può arrivare a 7 MB.

## Tradurlo

Tutti i testi stanno nel resource fork, creato da un solo file: copia
`res/strings_en.py` in `res/strings_xx.py`, traducilo, `./build.sh xx`. Il codice
non cambia. Ci sono anche le estensioni dei nomi, il nome del foglio e il
formato della pagina (`x_paper`: A4 o Letter).

## Prove

Provato in GSSquared con ROM 03, su System 5.0.4 e 6.0.4: dal Finder, e dentro
AppleWorks GS 1.1 in italiano (su 5.0.4). **Non provato:** i
messaggi per lo schermo a 320 punti e per la poca memoria, un
Apple IIgs vero, la ROM 01, altri programmi, Word 97 ed Excel 97 veri (i file sono stati aperti con
LibreOffice, antiword e xlrd), file registrati dai programmi DOS originali.

Compilazione, prove automatiche e origine del codice sono nel [README](README.md).

Licenza MIT - (C) 2026 Michele Di Paola
