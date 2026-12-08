# App Store: stránka verzie 1.0 (návrh z 25. 11. 2026)

> **Stav k 8. 12. 2026:** appka je zadarmo (`docs/ZADARMO_NAVRH_2026-12-07.md`), preto je dokument prepísaný bez Plus, Premium, cien a predplatného. Odpadli: predplatné v ASC (§5), sandbox test nákupov (§7) a odsek o nákupoch v poznámkach pre review (§4). Staré znenie je v gite pred týmto commitom. Čo zmeniť na webe, je v `docs/ZADARMO_WEB_A_APP_STORE_2026-12-08.md`.

Texty na skopírovanie do App Store Connect (ASC), kontrolný zoznam pred odoslaním a poznámky pre review. Čo je hotové, vychádza z `docs/V1_REMAINING_WORK.md` (stav 28. 10.), takže **stav v ASC over očami**. Limity a rozmery pochádzajú zo stránok Apple (prečítané 25. 11., zhrnutie z modelu; pri nahrávaní ich ASC aj tak skontroluje).

## 1. Čo je podľa našich poznámok hotové a čo zostáva

| Hotové (28. 10.) | Na tebe |
|---|---|
| Vekové hodnotenie (7 krokov) | **App Privacy:** päť častí „Set Up“ podľa tabuľky v §6, potom Publish |
| Zmluva Paid Apps, W-8BEN, Certificate of Foreign Status, DSA obchodník (pre bezplatnú appku netreba, nechať) | **Availability:** odškrtnúť China mainland (treba ICP) |
| 4 predplatné so slovenskými textami (nepripájať k verzii, nemazať, §5) | **Stránka verzie 1.0:** texty z §2, snímky z §3, demo účet a poznámky z §4, build |

Zmluvy a banka v ASC → Business bezplatná appka nepotrebuje (podľa mojich poznatkov, neoverené). Small Business Program a predplatné sa riešia, až keď sa platby vrátia.

## 2. Texty (kopíruj)

| Pole | Hodnota | Dĺžka / limit |
|---|---|---|
| Názov | **Encore Dance** (rovnaký ako pod ikonou; ak ho ASC neprijal, použi napríklad „Encore: tanečný denník“) | 12 / 30 |
| Podtitul | **Denník a zostavy tanečníka** | 26 / 30 |
| Propagačný text | Po lekcii zapíšeš poznámku, hlasovku alebo video a nájdeš ich pri správnej figúre. Zostavy na parkete, výsledky z KSIS a tréningy na jednom mieste. | 147 / 170 |
| Kľúčové slová | `tanec,tanečný šport,standard,latina,valčík,tango,slowfox,quickstep,samba,rumba,jive,KSIS` | 93 / 100 bajtov (diakritika má 2 bajty) |
| Kategória | Hlavná **Šport (Sports)**, vedľajšia **Zdravie a kondícia (Health & Fitness)** | |
| URL podpory | `https://www.encore-sk.com/support` | živá (overené 25. 11.) |
| URL marketingu | `https://www.encore-sk.com` | živá |
| URL zásad súkromia | `https://www.encore-sk.com/privacy` | živá |
| Copyright | `2026 Jakub Kalina` | |
| Verzia | `1.0` (pole „Čo je nové“ pri prvej verzii nie je) | |
| Uvoľnenie | **Manually release** (po schválení si sám vyberieš deň) | |
| Cena | **Free** (cena 0). Žiadne predplatné ani nákupy v appke | |

Názov a podtitul sa v hľadaní indexujú, preto sa ich slová (denník, zostavy, tanečníka) v kľúčových slovách nopakovať nemusia.

### Popis (1 928 / 4 000 znakov)
Platí len to, čo je v 1.0 zapnuté (`AppFeatures`: tréner, zdieľané videá aj živé zostavy s partnerom sú vypnuté, nespomínať ich). Žiadne ceny ani tvrdenia typu „najlepšia“ (pravidlo 2.3). Ani slovo o plánoch alebo o tom, že je appka zadarmo: cenu ukáže App Store sám a text tak nezostarne.

```
Encore je denník, plánovač zostáv a zápisník pre súťažných tanečníkov štandardných a latinskoamerických tancov. Po lekcii zapíšeš poznámku, nahráš hlasovku alebo video a nájdeš ich pri správnej figúre. Zostavy máš na parkete, výsledky z KSIS a tréningy na jednom mieste.

ČO V ENCORE NÁJDEŠ
• Rýchly zápis po lekcii: text, hlasovka alebo video za pár sekúnd. Všetko je v Denníku.
• Top 3 po lekcii: tri hlavné korekcie trénera ostanú na Domove, kým ich nezvládneš.
• Zostavy na parkete: poskladáš figúry v poradí, vidíš, kde na sále čo tancuješ, a koľko taktov zostava trvá. Zostáv na tanec môžeš mať koľko chceš.
• Detail figúry: video, poznámky (aj s hlasovkou alebo videom priamo vo vete), rytmus a takty. V knižnici je 100 základných figúr pre všetkých 10 tancov a pridáš aj vlastné.
• Porovnanie so vzorom: prekrytie, olovnica, sklon ramien a korekcie uložené k figúre. Časová os figúry ukáže prvý a posledný záber vedľa seba.
• Strih lekcie: hodinové video z lekcie rozdelíš na figúry.
• Kamera: vodováha, priesvitné video vzoru a metronóm v rytme tanca. Zrkadlo na cvičenie doma.
• Kalendár: tréningy, reflexie po tréningu a priority. Vývoj tréningov za mesiace a sezónu.
• Súťaže: tvoje výsledky z KSIS (kolá, krížiky, finále) a história na jednom mieste. Moja sezóna ukáže, v ktorom tanci dostávaš najmenej krížikov, a súťažný deň tance v poradí a pri každom tvoje Top 3.
• Nástroje: metronóm v taktoch a úderoch, AirPlay na televízor.
• Vzhľad: ikona appky, motív členskej karty a rámik profilovky.
• Členská karta v Apple Peňaženke, rýchle tlačidlá na zamknutej obrazovke a v Ovládacom centre.
• Súkromie: zámok Face ID, export tvojich dát a zmazanie účtu priamo v aplikácii.

Podmienky používania: https://www.encore-sk.com/terms
Zásady ochrany súkromia: https://www.encore-sk.com/privacy
Podpora: https://www.encore-sk.com/support

Encore je nezávislá aplikácia a nie je spojená so zväzom SZTŠ ani so systémom KSIS.
```

Text nespomína plány ani cenu, preto pravidlá 3.1.2 a 2.3.2 (predplatné) neplatia. Veta o nezávislosti je návrh: zníži riziko, že Apple (5.2) alebo zväz uvidí zdanie spolupráce. Odstráň ju, ak s ňou nesúhlasíš.

Anglické texty sú v §2b.

## 2b. Texty po anglicky (English, U.S.)
Appka je od 1. 12. aj po anglicky. V ASC pridaj jazyk **English (U.S.)** na stránke verzie. URL a kategória sú rovnaké.

| Pole | Hodnota | Dĺžka / limit |
|---|---|---|
| Názov | **Encore Dance** | 12 / 30 |
| Podtitul | **Diary and routines for dancers** | 30 / 30 |
| Propagačný text | After a lesson, save a note, voice memo or video and find it with the right figure. Routines on the floor, KSIS results and trainings in one place. | 147 / 170 |
| Kľúčové slová | `dance,ballroom,dancesport,standard,latin,waltz,tango,slowfox,quickstep,samba,rumba,jive,KSIS` | 92 / 100 bajtov |

### Popis po anglicky (2 127 / 4 000 znakov)
```
Encore is a diary, routine planner and notebook for competitive Standard and Latin ballroom dancers. After a lesson you save a note, a voice memo or a video and find it with the right figure. Your routines are laid out on the floor, and your KSIS results and trainings are in one place.

WHAT'S IN ENCORE
• Quick capture after a lesson: text, voice or video in a few seconds. Everything is in the Journal.
• Top 3 after a lesson: your coach's three main corrections stay on Home until you have them down.
• Routines on the floor: put figures in order, see where on the floor you dance each one and how many bars the routine takes. You can have as many routines per dance as you like.
• Figure detail: video, notes (even with a voice memo or video right in the sentence), rhythm and bars. The library has 100 basic figures for all 10 dances, and you can add your own.
• Compare with a reference: overlay, plumb line, shoulder tilt and corrections saved to the figure. The figure timeline shows the first and last shot side by side.
• Lesson cut: split an hour-long lesson video into figures.
• Camera: level, a see-through reference video and a metronome in the dance's tempo. A mirror for practice at home.
• Calendar: trainings, reflections after training and priorities. Training trends over months and the season.
• Competitions: your results from KSIS, the Slovak competition system (rounds, judges' crosses, finals), and your history in one place. My season shows which dance gets you the fewest crosses, and competition day lists your dances in order with your Top 3 for each.
• Tools: metronome in bars and beats, AirPlay to a TV.
• Appearance: app icon, member card theme and profile frame.
• Member card in Apple Wallet, quick buttons on the Lock Screen and in Control Center.
• Privacy: Face ID lock, export of your data and account deletion right in the app.

Terms of use: https://www.encore-sk.com/terms
Privacy policy: https://www.encore-sk.com/privacy
Support: https://www.encore-sk.com/support

Encore is an independent app and is not affiliated with the Slovak Dance Sport Federation (SZTŠ) or the KSIS system.
```

Snímky obrazovky pre angličtinu treba nafotiť z anglickej appky; bez nich ASC ukáže slovenské aj anglicky hovoriacim.

## 3. Snímky obrazovky

- **Povinné:** aspoň 1, najviac 10 na veľkosť. PNG alebo JPEG, bez priehľadnosti (alfa).
- **Veľkosť:** pošli len najväčšiu sadu **iPhone 6,9": 1320 × 2868 px** (na výšku, prípadne 1290 × 2796). Menšie iPhony si ASC zmenší sám, ak je rozhranie rovnaké. iPad netreba (appka je len pre iPhone).
- **Počet:** 6 až 8. Plán, obsah a nápisy sú v `docs/V1_RELEASE_READINESS.md` §3 (plátno, detail figúry, duel, Domov s Denníkom, Kalendár, Súťaže, modul zostavy, kamera so vzorom).
- **Štítky Plus a Premium na snímkach netreba:** funkcie nie sú za predplatné (pravidlo 2.3.2 sa týkalo len tých).
- Skutočné dáta, čas 9:41, bez cudzích osobných údajov (výsledky iných párov z KSIS zakryť).
- Video ukážka (App Preview) je voliteľná: 15 až 30 s, do 500 MB, H.264, na iPhone 886 × 1920.
- Podľa správ budú od apríla 2027 povinné aj snímky pre iPhone Duo (skladací). Teraz sa netýka.

## 4. Review: demo účet a poznámky

V ASC → verzia 1.0 → App Review Information: meno, e-mail a telefón kontaktu, **demo účet (e-mail + heslo, nesmie vypršať)** a poznámky. Heslo nikdy nedávaj do gitu.

Demo účet vytvor cez appku (registrácia e-mailom) a daj mi vedieť. Plán mu nastavovať netreba: všetci majú všetky funkcie.

Poznámky pre review (po anglicky):

```
Encore is a training diary and routine planner for competitive ballroom dancers (Standard and Latin).

Sign-in: please use the demo account below (e-mail and password). Sign in with Apple and Google are also offered on the sign-in screen.
Demo account: <e-mail> / <password>

The app is free. It offers no purchases or subscriptions, and every account has all features. The app is in Slovak and English and follows the iPhone language.

Account deletion: Profile > Settings > "Delete account and personal data" (confirmed with Face ID or the device passcode). Data export is in the same place ("Download my data").

Permissions: camera and microphone (recording training videos and voice notes), Photos (videos are saved to an "Encore" album), speech recognition (dictating notes), calendar (optional export of trainings), Face ID (optional app lock).

KSIS: competition results are read from the public pages of the Slovak ballroom competition system (KSIS) that the user opens inside the app and refreshes by tapping a button. Nothing is fetched in the background. Encore is independent and not affiliated with KSIS or the federation.

An owner console exists in the app but is visible only to the owner account (server-checked), so it is not available to reviewers.

Support: support@encore-sk.com
```

## 5. Predplatné v ASC: nepoužité

Verzia 1.0 nemá predplatné ani nákupy. Ak v ASC skupina „Encore“ a 4 produkty (`com.jakub.encore.sub.plus.monthly`, `.plus.annual`, `.premium.monthly`, `.premium.annual`) už sú:
- **nemaž ich:** ID sa po zmazaní nedajú znova použiť;
- **nepripájaj ich k verzii:** na stránke verzie v časti „In-App Purchases and Subscriptions“ nemá byť nič.

Že nepripojené predplatné recenziu nezdrží, vychádza z mojich poznatkov, neoveril som to. Ceny, úrovne a ďalšie nastavenia produktov sú v gite pred 8. 12. a vrátia sa, až keď sa platby vrátia.

## 6. App Privacy (z `Encore/PrivacyInfo.xcprivacy`)

Všetko: **prepojené s používateľom, nie na sledovanie, účel „App Functionality“.**

| Kategória v ASC | Typ |
|---|---|
| Contact Info | Email Address, Name |
| Identifiers | User ID |
| User Content | Audio Data, Other User Content |
| Other Data | Other Data Types |

Appka nesleduje (tracking = nie), nemá reklamu ani analytiku. Videá ostávajú vo Fotkách (zdieľané videá sú vypnuté). Rozhrania Apple, ktoré vyžadujú dôvod: UserDefaults (CA92.1), voľné miesto (E174.1), časové značky súborov (C617.1). Všetky sú v manifeste, nič ďalšie kód nepoužíva (overené 25. 11.).

## 7. Pred odoslaním (kontrolný zoznam)

1. **Build:** vyber najnovší z TestFlightu. Exportnú zhodu rieši `ITSAppUsesNonExemptEncryption = false` (appka používa len HTTPS a SHA-256).
2. **Demo účet** a poznámky z §4.
3. **E-maily:** zmena zabudnutého hesla je overená (25. 11., Jakub). Ešte zaregistruj v TestFlight verzii nový účet e-mailom mimo tímu a over, že potvrdzovací e-mail príde (zo servera to overiť nejde, 5 e-mailových účtov je potvrdených, ale môžu byť tvoje).
4. **Supabase nesmie spať počas review.** Free projekt sa uspí, ak má za týždeň málo aktivity v databáze (podľa Supabase stačí pár dopytov denne). Teraz máš Free. Buď appku denne otváraj, alebo zapni Pro na mesiac okolo odoslania (25 USD, potom sa dá vrátiť na Free), alebo daj databáze úlohu `keep_project_awake` (`pg_cron` raz za 6 hodín prečíta jednoriadkovú tabuľku `app_config`; SQL čaká na tvoje áno).
5. **Skúška, že appka nikde nežiada platbu:** prejdi Profil, Nástroje, Kalendár, Súťaže, Figúry a Vzhľad a skús strih lekcie, porovnanie videa a súťažný deň. Nič sa nemá zamykať ani ukázať okno s cenami. Na skutočnom iPhone som to neskúšal.
6. **Skúška na iPhone:** zámok Face ID a prepínač appiek, metronóm pri zamknutom telefóne (inak treba odstrániť režim audio na pozadí, pravidlo 2.5.4), kamera bez mikrofónu, lietadlový režim a pásik „Bez internetu“, KSIS „Aktualizovať“, Wallet.
7. **Web:** `/privacy`, `/terms`, `/support`, `/delete-account`, `/add/…` a `apple-app-site-association` sú živé (overené 25. 11.). **Odkazy `/quick/<akcia>` dávajú 404** (web, Antigravity): s nainštalovanou appkou ich otvorí appka, bez nej by človek videl chybu.
8. Pri odoslaní zvoľ **Manually release**.

## 8. Riziká pri review

- **KSIS (pravidlo 5.2.2, služba tretej strany):** nemáš písomný súhlas zväzu. Zmierňuje to, že appka nič nečíta na pozadí a číta len stránku, ktorú používateľ sám otvorí. Veta o nezávislosti v popise a vysvetlenie v poznámkach pre review to podporujú. E-mail zväzu je pripravený v `docs/KSIS_SZTS_EMAIL.md`.
- **Spiaci kód platieb (2.3.1):** v appke ostáva kód platieb (`AppFeatures.paidPlans = false`), nič ho nezapína a nič z neho nie je vidieť. Pravidlo 2.3.1 spomína „hidden, dormant or undocumented features“; presné znenie som nevedel znova overiť. Riziko je malé a zmizne, ak sa kód platieb zmaže (otázka 1 v `docs/ZADARMO_NAVRH_2026-12-07.md`).
- **Mŕtvy server počas review:** pozri §7 bod 4.
- **Skrytá funkcia (2.3.1):** konzola majiteľa je len pre majiteľa, v poznámkach je to uvedené.

## 9. Hlavička a výsledky vyhľadávania (nové, iOS 27)

Hlášky „Supported sizes include 5244 × 2950px and 3840 × 1646px“ a „… 5244 × 2950px, 3840 × 2560px and 1920 × 1280px“ **nie sú o snímkach obrazovky**. Sú to dve nové, podľa všetkého voliteľné miesta na široký obrázok (tzv. creative assets), ktoré App Store ukazuje od iOS 27 a iPadOS 27. Tvoje snímky 1320 × 2868 patria do sekcie **Screenshots** a tam sú v poriadku. Do hlavičky ani do vyhľadávania sa nezmestia, lebo sú na výšku a tieto miesta chcú na šírku.

| Miesto | Pomer | Rozmer | Formát | Kľúčový obrázok musí byť v |
|---|---|---|---|---|
| Hlavička stránky appky (header) | 21:9 | 3840 × 1646 | PNG | 1646 × 661 px od x 1097, y 493 |
| Výsledky vyhľadávania (search) | 3:2 | 1920 × 1280 až 3840 × 2560 | PNG alebo JPEG | do 2168 × 1030 px od x 836, y 765 |
| **Univerzálny** súbor (obe miesta naraz) | 16:9 | **5244 × 2950** | PNG | 1402 × 962 px od x 1921, y 660 |

- Bez priehľadnosti (alfa). Stačí **jeden univerzálny PNG 5244 × 2950** pre obe miesta (Apple to výslovne dovoľuje).
- Bez týchto obrázkov App Store ukáže vo vyhľadávaní tvoje snímky, náhľadové videá a udalosti (najviac tri snímky). Na odoslanie ich podľa Apple netreba.
- Dá sa pridať spolu s verziou alebo neskôr cez Asset Library.
- Pravidlá Apple pre tento obrázok: povolený je krátky text, nesmie byť cena, zľava, adresa webu, značka © ani tvrdenia, ktoré sa nedajú overiť (ocenenia), ani logá iných platforiem alebo obchodov, ani označenia od Apple (Editor's Choice). Obsah musí sedieť na vekové hodnotenie 4+ a na pravidlo 2.3.
- Apple dáva na stránke App Store asset best practices šablóny pre Figma, Photoshop, Pixelmator a Sketch.
- Rozmery a oblasti pochádzajú zo zhrnutia stránky Apple („Creative assets specifications“), over ich v šablóne pred nahraním.
- **Hotové 25. 11.:** univerzálny PNG 5244 × 2950 bez alfy (10,6 MB) je v `~/Documents/Encore-promo/out/appstore/encore-appstore-universal-5244x2950.png`. Zdroj je kompozícia `AppStoreArt` v projekte Encore-promo (`npx remotion still src/index.ts AppStoreArt out/appstore/universal-raw.png --image-format=png`): zamatové pozadie, zlaté kruhy, nápis „Denník. Zostavy. Výsledky.“ a dva telefóny so skutočnými obrazovkami (ukážkové dáta). Všetko kľúčové je v bezpečnej oblasti, text je veľký, lebo na telefóne bude obrázok široký asi 400 bodov.
