# AWGS Convert

Un accessorio di scrivania (NDA) per Apple IIgs (GS/OS, System 5.0.4 o successivo) che converte i
file dei programmi MS-DOS, di Office e OpenDocument, di AppleWorks e di AppleWorks GS
dall'uno all'altro. In inglese e in italiano. ([English](README.md))

| Legge | Crea |
|---|---|
| **Testi:** DOS (code page 850 e 437), Windows, GS/OS e Teach, WordStar da 3 a 7, WordPerfect 4, 5 e per IIgs, RTF, **Word (.doc, .docx)**, **OpenDocument (.odt)**, AppleWorks, AppleWorks GS, MouseWrite | **Word (.doc, .docx)**, **OpenDocument (.odt)**, RTF, testo DOS e Windows, WordPerfect 4.2, Teach, testo GS/OS, AppleWorks, **AppleWorks GS**, WordPerfect per IIgs |
| **Tabelle:** dBASE e FoxPro (DBF), Lotus 1-2-3 (WKS, WK1), CSV, DIF, VisiCalc, **Excel (.xls, .xlsx)**, **OpenDocument (.ods)**, database e foglio di AppleWorks, foglio di AppleWorks GS, MouseCalc | **Excel (.xls, .xlsx)**, **OpenDocument (.ods)**, **foglio di AppleWorks GS**, CSV con virgole o punto e virgola, DIF, foglio e database di AppleWorks, MouseCalc |

## Installazione

Copia `AWGS.Convert` in `System/Desk.Accs` del disco di avvio e riavvia: lo trovi
nel menu Mela di ogni programma con le finestre e lo schermo a 640 punti, anche
AppleWorks GS. In memoria resta meno di 1 KB; il convertitore (64 KB) viene
caricato quando lo apri e se ne va quando finisce, quindi il disco di avvio deve
essere inserito. Altre parti (64 KB l'una, una per volta) vanno e vengono solo per i
file Word, Excel e OpenDocument, i fogli di AppleWorks GS, DIF, VisiCalc e MouseCalc;
per leggere .docx, .xlsx, .odt e .ods servono altri 128 KB. Mentre è aperto, i menu del
programma aspettano. Il pulsante Aiuto spiega come si usa e cita gli autori dei
lavori da cui nasce.

## Che cosa passa

- Word: neretto, corsivo, sottolineato, apice, pedice, tabulazioni, salti di
  pagina. Non passano font, corpi, figure, intestazioni, piè di pagina e note.
- Excel: testi, numeri con il loro formato, date, larghezza delle colonne e le
  formule di Lotus e di AppleWorks GS che esistono anche in Excel. Le altre
  diventano il loro ultimo valore, e il messaggio finale le conta. Le formule di
  AppleWorks (8 bit) diventano valori.
- Da Word 97: gli stessi stili, anche quando vengono da uno stile con un nome;
  le tabelle diventano righe con tabulazioni. Restano fuori note, intestazioni,
  figure e testo eliminato. Fino a 8 MB. I file di Word 6/95 non vengono letti.
- Verso un foglio di AppleWorks GS: il primo foglio visibile (il messaggio finale
  conta le celle degli altri), fino a 9999 righe, testi fino a 250 caratteri,
  date come testo (2026-12-27) e le formule che esistono anche in AppleWorks GS.
  Una formula che lì darebbe un altro risultato diventa il suo ultimo valore:
  quelle che mettono un numero in un testo, che calcolano con una data, che
  cercano una divisione per zero (`ISERROR(A1/B1)`) o che comprendono la propria
  cella. `ROUND` può differire nell'ultima cifra quando il numero è a metà.
- I database di AppleWorks GS non vengono letti né creati: prima registrali come testo.
- I caratteri passano per quelli del IIgs: chi non c'è diventa `?` e viene contato.
- Un file Word o Excel 97 creato qui può arrivare a 7 MB.
- .xlsx e .ods: il primo foglio visibile, fino a 16383 righe e 255 colonne, testi fino a 250 caratteri, formule
  (relative, fisse, intervalli, condivise; non quelle che guardano altri fogli o usano nomi), aspetto dei numeri, date,
  larghezze, neretto, allineamento. Una data con l'ora diventa testo. Non passano colori, bordi e grafici.
- .docx e .odt: come Word 97. I file creati qui non sono compressi: più grandi, ma scritti molto prima.
  Ogni file che contengono viene controllato con il suo CRC: se è danneggiato viene rifiutato. I file con una
  password non vengono letti.
- DIF ha solo valori, in ASCII (`Citta'`), senza formule né larghezze.
- I file VisiCalc (/SS) hanno le formule ma non i risultati. Excel e i programmi OpenDocument le calcolano quando aprono
  il file; AppleWorks GS no, e il programma lo dice: lì Seleziona tutto, Copia e Incolla le calcolano.
- MouseCalc: 62 colonne e 254 righe; le sue funzioni diventano le stesse degli altri, le date diventano testo.
- MouseWrite viene solo letto: mancava il programma per provare un file creato qui. Le sue righe tornano paragrafi.

## Tradurlo

Tutti i testi stanno nel resource fork, creato da un solo file: copia
`res/strings_en.py` in `res/strings_xx.py`, traducilo, `./build.sh xx`. Il codice
non cambia. Ci sono anche le estensioni dei nomi, il nome del foglio e il
formato della pagina (`x_paper`: A4 o Letter).

## Prove

Provato su un Apple IIgs vero, ROM 03, con documenti veri di Office 97; i file creati sono stati aperti anche in
Microsoft Office, oltre che con LibreOffice, antiword e xlrd. Negli emulatori: GSSquared con ROM 03, su System 5.0.4
e 6.0.4, dal Finder e dentro AppleWorks GS 1.1 in italiano (su 5.0.4); KEGS con ROM 01, su System 6.0.1 e 6.0.4,
dal Finder. **Non provato:** i
messaggi per lo schermo a 320 punti e per la poca memoria, un
Apple IIgs vero con ROM 01, altri programmi, MouseCalc vero (i suoi file sono stati riletti dal convertitore di 6502retro), documenti veri di MouseWrite e VisiCalc, un foglio con celle che dipendono l'una dall'altra in circolo
(AppleWorks GS non riuscirebbe ad aprirlo), file registrati dai programmi DOS originali.

## Crediti

- [pct-tools](https://github.com/Micheledipaola/pct-tools) (GS Transporter Tools), Michele Di Paola: il motore di conversione.
- [A2Works e A2Convert](https://github.com/mac512cl/A2Works), José Ricci: l'idea di Office 97 sull'Apple II; nessun codice è stato usato.
- [brejouxworks](https://github.com/antoinevignau/brejouxworks), Antoine Vignau: il sorgente ricostruito di AppleWorks GS; nessun codice è stato usato.
- [RetroCalc](https://github.com/6502retro/retrocalc), [MouseCalc 2.0](https://github.com/6502retro/mousecalc-2.0-for-apple-), [MouseWrite](https://github.com/6502retro/mousewrite) e gli altri, Jonathan Adar (6502Retro): come sono fatti i file di MouseCalc e MouseWrite, e l'idea di OpenDocument sull'Apple II; nessun codice è stato usato, solo l'inizio di un foglio MouseCalc vuoto, da [RetroInv](https://github.com/6502retro/retroinv-for-apple-ii) (licenza MIT, (C) 2026 Jonathan Adar).
- [Merlin 32](https://github.com/apple2accumulator/merlin32), Brutal Deluxe Software e Bill Chatfield: l'assemblatore.
- [GSSquared](https://github.com/jawaidbazyar2/gssquared), Jawaid Bazyar: l'emulatore per le prove.

Compilazione, prove automatiche e origine del codice sono nel [README](README.md).

Licenza MIT - (C) 2026 Michele Di Paola
