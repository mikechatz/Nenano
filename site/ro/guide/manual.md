---
title: Manual
description: Cum se folosește Nenano, pluginul de notație bizantină pentru MuseScore Studio 4. Toate filele explicate, cu ce are nevoie un psalt din notația pe portativ.
---

# Manual

<div class="cover">

![Nenano](/icon-512.png)

<p class="cover-title">Nenano</p>
<p class="cover-sub">Manual</p>
<p class="cover-meta">Versiunea 1.0 · pentru MuseScore Studio 4<br>Michaïl Chatziasemidis<br>mikechatz.github.io/Nenano</p>
</div>

[⬇ Descărcați manualul (PDF)](/manual-ro.pdf){.dl-btn target="_blank"}

Acest manual este pentru muzicienii care citesc notația psaltică bizantină. Acolo unde Nenano are nevoie de o idee din notația pe portativ (cele cinci linii ale muzicii occidentale), ea este explicată aici în câteva cuvinte. Numele butoanelor sunt date așa cum apar când limba pluginului este româna (fila **Setări → Limba**).

## Două notații, o singură melodie {#two-notations}

MuseScore scrie muzica pe **portativ**: cinci linii, unde fiecare notă are o înălțime fixă și o durată scrisă. Nenano scrie **semnele bizantine** ale aceleiași melodii deasupra portativului și le ține pe cele două în acord:

- scrieți un semn în Nenano și notele apar pe portativ;
- scrieți sau schimbați note pe portativ și semnele urmează.

MuseScore cântă portativul, deci ce auziți este întotdeauna ce este scris acolo. Nenano doar se îngrijește ca portativul să spună ce spun semnele, la înălțimile scării glasului (72 de moria la octavă).

Două lucruri există în notația pe portativ de care notația bizantină nu are nevoie. Nenano vi le cere o singură dată:

- **La ce înălțime este baza glasului.** Notația bizantină numește treptele relativ (Ni, Pa, Vu…); portativul are nevoie de înălțimi absolute. Vedeți [baza glasului](#echos).
- **Ce valoare scrisă este un timp.** Un semn fără semn de timp durează un timp (hronos); portativul are nevoie de o valoare de notă pentru el. Vedeți [hronosul](#chronos).

## Primii pași {#first-steps}

1. Deschideți o partitură în MuseScore (sau faceți una nouă cu un singur portativ).
2. Deschideți Nenano: **Pluginuri → Composing/arranging tools → Nenano**.
3. În fila **Instrumente**, setați portativul la **Bizantin cu portativ**.
4. În fila **Glas**, apăsați **Alegeți mărturia inițială…** și alegeți glasul.
5. Apăsați o notă sau o pauză în partitură, apoi un semn în fila **Sunete**. Se scrie acolo, iar timpul următor este selectat, gata pentru semnul următor.

Puteți și să introduceți note în MuseScore ca de obicei: Nenano scrie semnele pentru ele.

## Fereastra {#window}

<div class="figure">

![](/img/ro-tab0.jpg){.shot}

<p class="caption">Fereastra Nenano, cu troparul Sfântului Dimitrie scris în ea.</p>
</div>

- **Sus**: numele portativului pe care lucrează Nenano și **textul**: câte o căsuță pentru fiecare semn, mărturie și mărturie inițială. Apăsați o căsuță ca s-o selectați (nota este selectată și în partitură); cu Shift+clic selectați mai multe.
- **Filele**, descrise mai jos.
- **Jos**: un rând unde Nenano spune ce a făcut sau de ce nu a putut, și **Închide**.

Fereastra poate fi minimizată cât timp lucrați. Pot fi deschise mai multe ferestre deodată; ele se urmează una pe alta.

**Selecția.** Tot ce scrieți merge pe ce este selectat: o căsuță din text sau note în partitură. Puteți selecta mai multe note trăgând peste ele în partitură sau cu Ctrl+clic una câte una. Atunci barele, semnele de expresie, alterațiile, ftorale și hroile se pun pe fiecare; un semn de timp se pune doar pe prima.

**Nimic nu este împins.** Un semn scris peste altele le înlocuiește, ca în MuseScore; ce urmează nu se mută. Un semn care ia mai puțin timp lasă o pauză.

**Anulare.** Anularea din MuseScore (Ctrl+Z) anulează ce a scris Nenano, câte un pas.

## Fila Sunete {#tones}

<div class="glyph-strip"><span class="eq-label">Câteva semne din paletă:</span><span class="bz-row"><span class="bz">&#xE000;</span><span class="bz">&#xE001;</span><span class="bz">&#xE004;</span><span class="bz">&#xE040;</span><span class="bz">&#xE021;</span><span class="bz">&#xE001;&#xE0F0;</span><span class="bz">&#xE139;&#xE152;</span></span></div>

Semnele de cantitate și pauzele, pe secțiuni: **Ison**, **Suitoare**, **Coborâtoare**, **Pauze**, **Literele isocratului**, **Literele parallaghiei**. Cifra mică din fiecare căsuță este pasul pe care îl face (+1, −2…).

- Apăsați o căsuță pentru a scrie semnul pe selecție.
- **Mai multe** arată semnele mai rar folosite. Cu clic dreapta pe o căsuță o ascundeți sau o arătați în paletă.
- **Mărturie (automată)**: scrie după semnul selectat mărturia treptei la care ajunge melodia acolo. Apăsați-l din nou pe același semn și mărturia este ștearsă.
- **Aliniază la scară**: notele revin la scara glasului (alterațiile sunt scoase; atracția lui Zo rămâne). Pe semnele selectate sau pe tot textul.
- **◀ ▶** mută selecția; **Șterge** șterge semnul selectat (timpul lui rămâne ca pauză; nimic nu se mută).

## Fila Timp · Expresie · Bare {#time}

<div class="figure">

![](/img/ro-tab1.jpg){.shot}

<p class="caption">Fila Timp · Expresie · Bare.</p>
</div>

### Hronosul {#chronos}

<div class="glyph-eq">
<span class="eq-label">Cu ison = ♩:</span>
<span><span class="bz">&#xE000;</span> = ♩</span>
<span><span class="bz">&#xE000;&#xE0D0;</span> = ♩‿♩</span>
<span><span class="bz">&#xE001;&#xE021;&#xE0F0;</span> = ♪ ♪</span>
</div>

**Chronos: un timp al textului = (ison = …)** spune ce valoare scrisă este un timp bizantin. Cu **ison = ♩**, un semn fără semn de timp se scrie ca pătrime, cu clasmă devine doime, cu gorgon două optimi. Cu **ison = ♪** aceeași melodie se scrie în optimi.

Aceasta **nu** schimbă viteza. Viteza este dată de indicația de tempo a MuseScore (de exemplu ♩ = 120), iar notele de pe portativ nu sunt niciodată schimbate de ea. Alegeți valoarea care se potrivește cu felul în care este scris portativul: dacă portativul este în optimi, alegeți ♪.

Alegeți valoarea, apoi **Scrie-l**. Fără nimic sau cu primul semn selectat, este pentru tot textul; pe alt semn sau timp, de acolo încolo. **Afișează în partitură** arată sau ascunde indicația.

### Semne de timp

Secțiunile **Semne de timp care măresc durata** (clasma, apli, dipli…), **Semne de timp care împart durata** (gorgon, digorgon…) și **Semne de timp care măresc și împart durata deodată** (argon…). Apăsați unul ca să-l puneți pe semnul selectat; apăsați-l din nou ca să-l scoateți. Un semn care adaugă timp scrie peste ce urmează; unul care ia timp lasă o pauză. **Fără semn de timp** le scoate pe toate. Semnele pe care un caracter nu le poate primi sunt gri.

Butonul de sus al gorgonului scrie mereu gorgonul deasupra, cel de jos dedesubt (acolo unde caracterul îl primește dedesubt).

### Expresie

Varia, psifiston, omalon, sindesmosul (legato pe portativ), eteronul, coronisul (coroană pe portativ), crucea și **cratima**:

- **Cratima** leagă un semn de următorul de aceeași înălțime: pe portativ cele două note sunt legate (legato de prelungire) și sună ca una. Cu mai multe semne selectate, îl leagă pe fiecare de următorul.
- Dacă cele două note au același nume dar diferă doar printr-o alterație, cratima îi dă celei din afara scării înălțimea scării, apoi le leagă.

### Bare bizantine și numere de timpi

**Barele bizantine** sunt semne ale textului bizantin. Nu schimbă barele de măsură ale MuseScore.

**Numerele de timpi** sunt cifrele mici care spun câți timpi are o măsură. Un număr de timpi se pune imediat după o bară, deci puneți întâi bara. **Creează +** face un număr al dvs.; este păstrat pentru orice partitură. Cu clic dreapta pe un număr creat de dvs. îl ștergeți.

## Fila Alterații · Ftorale {#accidentals}

<div class="figure">

![](/img/ro-tab2.jpg){.shot}

<p class="caption">Fila Alterații · Ftorale.</p>
</div>

- **Bemoli și diezi**: coboară sau urcă nota cu 2, 4, 6 sau 8 moria.
- **Ftorale**: schimbă scara de la acea notă încolo, până la următoarea ftoră sau mărturie inițială. Selectați o mărturie și ftora se pune pe ea; selectați mărturia inițială și acționează pentru toată secțiunea ei.
- **Hroi**: zygos și kliton (pe Di), spathi (pe Ke sau Ga), fiecare în octava ei.
- O ftoră sau hroă pe care nota selectată nu o poate primi este gri. Cu mai multe note selectate, notele care nu o pot primi sunt sărite.
- **Fără alterație**, **Fără ftoră** le scot. **Aliniază la scară** ca în fila Sunete.

## Fila Mărturii personalizate {#martyriai}

<div class="figure">

![](/img/ro-tab3.jpg){.shot}

<p class="caption">Fila Mărturii personalizate.</p>
</div>

Alcătuiți singuri o mărturie: **litera**, **semnul**, **liniuțele** (octava) și dacă litera stă deasupra semnului sau sub el. Previzualizarea o arată.

- **Scrie această mărturie** o scrie după semnul selectat. Este păstrată așa cum ați alcătuit-o; dacă litera sau octava ei nu este treapta la care ajunge melodia acolo, este subliniată.
- **Mărturie (automată)** ca în fila Sunete: apăsat din nou pe același semn, șterge mărturia.
- **Șterge mărturia** șterge mărturia de după semnul selectat (sau mărturia selectată).

## Fila Glas {#echos}

<div class="figure">

![](/img/ro-dialog.jpg){.shot}
![](/img/ro-tab4.jpg){.shot}

<p class="caption">Dialogul Alegeți mărturia inițială și, dedesubt, fila Glas.</p>
</div>

**Alegeți mărturia inițială…** deschide lista celor opt glasuri, fiecare cu mărturiile lui inițiale așa cum se scriu. **Arată ftorele diatonice** adaugă la mărturie ftora opțională. **Aplică** o scrie.

**Baza glasului se scrie ca** — două căsuțe, un nume de notă și un număr de octavă — spune la ce înălțime de pe portativ este baza glasului. De exemplu, **D 4** înseamnă că baza se scrie ca re-ul de imediat deasupra do-ului central. Alături vedeți ce înseamnă aceasta pentru Pa (de exemplu *Pa = D4 · 293,7 Hz*). Schimbați-o și tot portativul urcă sau coboară; semnele rămân aceleași. Alegeți ce se potrivește vocii sau instrumentului.

Unde acționează:

- Cu mărturia inițială selectată (sau nimic, sau prima notă), alegerea schimbă acea mărturie.
- Cu altă notă sau pauză selectată, acolo se pune o nouă mărturie inițială (o schimbare de glas în mijlocul textului).
- Cu mai multe semne selectate, noul glas este doar pentru ele.

Când schimbați glasul alegeți ce rămâne: **Semnele rămân, notele se mută la noua bază** sau **Notele rămân, semnele se recitesc**.

**Textul începe la nota selectată** mută începutul textului bizantin (și mărturia lui inițială) la nota selectată.

## Fila Instrumente {#instruments}

<div class="figure">

![](/img/ro-tab5.jpg){.shot}

<p class="caption">Fila Instrumente.</p>
</div>

Ce portative din partitură au notație bizantină:

- **Fără bizantin**: un portativ obișnuit.
- **Bizantin cu portativ**: semnele deasupra portativului.
- **Numai bizantin** (experimental): liniile și notele sunt ascunse; se văd doar semnele. Notele sună în continuare.

**Restabilește** arată din nou portativul și notele lui. O schimbare aici este un pas de anulare.

## Fila Paletă la distanță {#remote}

<div class="figure">

![](/img/ro-tab6.jpg){.shot}
![](/img/phone-en.jpg){.shot .phone}

<p class="caption">Fila Paletă la distanță și paleta pe un telefon.</p>
</div>

Folosiți telefonul, tableta sau alt calculator din aceeași rețea Wi-Fi ca paletă. Apăsați **Pornește**, apoi scanați codul QR. Pagina de pe telefon are aceleași file ca această fereastră (în afară de aceasta). Ce apăsați pe telefon se scrie în partitură; fereastra poate rămâne minimizată și nu este readusă niciodată de ele. **Oprește** o oprește. Instalarea este explicată la [Instalare](./install#phone).

## Fila Setări {#settings}

<div class="figure">

![](/img/ro-tab7.jpg){.shot}

<p class="caption">Fila Setări.</p>
</div>

- **Limba** ferestrei: engleză, greacă veche sau română. **Culorile ferestrei**: ca MuseScore, deschise sau închise.
- **Microtonuri**: înălțimile celor 72 de moria. **Alterații microtonale pe portativ**: exacte (Wyschnegradsky), săgeți orientative (Gould) sau niciuna (înălțimea rămâne exactă; lipsește doar semnul).
- **Hronosul pentru un text fără indicație**: valoarea implicită a hronosului de mai sus.
- **Gorgon cu punct**: ¾ + ¼ după Hrisant, sau ca în Neanes.
- **Legătura pe portativ se scrie cu cratima**: dedesubt sau deasupra.
- **Atracții**: atracția lui Zo și până unde ajunge, moria ei, Ke din leghetos și atracțiile fiecărui glas, fiecare activă doar când este bifată.
- **Trei note scrise pe portativ… devin petasti**: când citește Nenano un petasti de pe portativ.
- **Pauzele portativului**: dacă fiecare pauză a portativului se scrie ca pauză bizantină.
- **Un semn scris peste altele**: dacă notele de după el urmează semnele sau își păstrează înălțimea.
- **Ftorale din portativ**: dacă Nenano propune o ftoră acolo unde altfel ar fi nevoie de multe alterații.
- **Mărimi și înălțimi** ale semnelor și mărturiilor, și dacă baza glasului și înălțimea ei se arată lângă mărturia inițială.
- **Tastatura și fereastra**: dacă tastatura revine la partitură după un clic, dacă paleta pornește introducerea notelor, dacă fereastra se minimizează când lucrați pe alt instrument.
- **Tenuto, accent, legato** pe portativ: încercați-le întâi pe o partitură de probă.
- **Alterații, moria absolute**: mărimea fiecărui bemol și diez.

## Fila Diagnoză {#diagnostics}

<div class="figure">

![](/img/ro-tab8.jpg){.shot}

<p class="caption">Fila Diagnoză.</p>
</div>

Teste ale ce îi permite MuseScore unui plugin, pentru o partitură de probă cu o notă selectată: alterația de 72 de moria, tenuto, legato, fereastra și indicațiile de tempo (dacă hronosul se potrivește cu portativul și ce tempo cântă MuseScore). Raportul de dedesubt poate fi copiat și trimis împreună cu o semnalare de problemă.
