# App Store: stránka verzie 1.0 (návrh z 25. 11. 2026)

Texty na skopírovanie do App Store Connect (ASC), kontrolný zoznam pred odoslaním a poznámky pre review. Čo je hotové, vychádza z `docs/V1_REMAINING_WORK.md` (stav 28. 10.), takže **stav v ASC over očami**. Limity a rozmery pochádzajú zo stránok Apple (prečítané 25. 11., zhrnutie z modelu; pri nahrávaní ich ASC aj tak skontroluje).

## 1. Čo je podľa našich poznámok hotové a čo zostáva

| Hotové (28. 10.) | Na tebe |
|---|---|
| Zmluva Paid Apps, W-8BEN, Certificate of Foreign Status, DSA obchodník | **App Privacy:** päť častí „Set Up“ podľa tabuľky v §6, potom Publish |
| 4 predplatné so slovenskými textami, úrovňami a review screenshotom | **Small Business Program:** prihlásiť sa (neprihlási sa samo, provízia 15 % platí od 15 dní po konci mesiaca schválenia) |
| Vekové hodnotenie (7 krokov) | **Predplatné** do stavu Ready to Submit a pripojiť k verzii 1.0 |
| | **Availability:** odškrtnúť China mainland (treba ICP) |
| | **Stránka verzie 1.0:** texty z §2, snímky z §3, demo účet a poznámky z §4, build |

Skontroluj v ASC → Business, že zmluvy a banka majú stav **Active**. Bez toho sa predplatné nedá predávať.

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
| Ceny | Free; predplatné 5,99 / 49,99 € (Plus), 14,99 / 129,99 € (Premium) v základnej krajine | |

Názov a podtitul sa v hľadaní indexujú, preto sa ich slová (denník, zostavy, tanečníka) v kľúčových slovách nopakovať nemusia.

### Popis (2 116 / 4 000 znakov)
Platí len to, čo je v 1.0 zapnuté (`AppFeatures`: tréner, zdieľané videá aj živé zostavy s partnerom sú vypnuté, nespomínať ich). Žiadne ceny ani tvrdenia typu „najlepšia“ (pravidlo 2.3).

```
Encore je denník, plánovač zostáv a zápisník pre súťažných tanečníkov štandardných a latinskoamerických tancov. Po lekcii zapíšeš poznámku, nahráš hlasovku alebo video a nájdeš ich pri správnej figúre. Zostavy máš na parkete, výsledky z KSIS a tréningy na jednom mieste.

ČO V ENCORE NÁJDEŠ
• Rýchly zápis po lekcii: text, hlasovka alebo video za pár sekúnd. Všetko je v Denníku.
• Zostavy na parkete: poskladáš figúry v poradí, vidíš, kde na sále čo tancuješ, a koľko taktov zostava trvá.
• Detail figúry: video, poznámky (aj s hlasovkou alebo videom priamo vo vete), rytmus a takty. V knižnici je 100 základných figúr pre všetkých 10 tancov a pridáš aj vlastné.
• Kamera: vodováha, priesvitné video vzoru a metronóm v rytme tanca. Zrkadlo na cvičenie doma.
• Kalendár: tréningy, reflexie po tréningu a priority.
• Súťaže: tvoje výsledky z KSIS (kolá, krížiky, finále) a história na jednom mieste.
• Nástroje: metronóm v taktoch a úderoch, AirPlay na televízor.
• Členská karta v Apple Peňaženke, rýchle tlačidlá na zamknutej obrazovke a v Ovládacom centre.
• Súkromie: zámok Face ID, export tvojich dát a zmazanie účtu priamo v aplikácii.

FREE, PLUS A PREMIUM
Free ostáva zadarmo: Denník a poznámky, plátno (jedna zostava na tanec), knižnica figúr, kamera, zrkadlo, metronóm a výsledky z KSIS.
Plus pridáva: neobmedzené zostavy, Top 3 priority po lekcii, Moju sezónu, vývoj tréningov, súťažný deň, strih hodinového videa z lekcie na figúry a vzhľad aplikácie.
Premium pridáva k Plus: porovnanie so vzorom (prekrytie, olovnica, sklon ramien, korekcie) a časovú os figúry.

PREDPLATNÉ
Plus a Premium sú predplatné s automatickým obnovením (mesačné alebo ročné). Platba sa strhne z tvojho Apple ID pri potvrdení nákupu. Predplatné sa obnovuje automaticky, kým ho nezrušíš aspoň 24 hodín pred koncom aktuálneho obdobia. Spravuješ ho v Nastaveniach iPhonu pod svojím Apple ID.

Podmienky používania: https://www.encore-sk.com/terms
Zásady ochrany súkromia: https://www.encore-sk.com/privacy
Podpora: https://www.encore-sk.com/support

Encore je nezávislá aplikácia a nie je spojená so zväzom SZTŠ ani so systémom KSIS.
```

Pravidlá, ktoré text spĺňa: 3.1.2 (opis predplatného, obnovenie, zrušenie, odkazy na podmienky a zásady) a 2.3.2 (pri funkciách za predplatné je uvedené, v ktorom pláne sú). Veta o nezávislosti je návrh: zníži riziko, že Apple (5.2) alebo zväz uvidí zdanie spolupráce. Odstráň ju, ak s ňou nesúhlasíš.

Anglické texty sú v §2b.

## 2b. Texty po anglicky (English, U.S.)
Appka je od 1. 12. aj po anglicky. V ASC pridaj jazyk **English (U.S.)** na stránke verzie a pri každom predplatnom. URL, kategória a ceny sú rovnaké.

| Pole | Hodnota | Dĺžka / limit |
|---|---|---|
| Názov | **Encore Dance** | 12 / 30 |
| Podtitul | **Diary and routines for dancers** | 30 / 30 |
| Propagačný text | After a lesson, save a note, voice memo or video and find it with the right figure. Routines on the floor, KSIS results and trainings in one place. | 147 / 170 |
| Kľúčové slová | `dance,ballroom,dancesport,standard,latin,waltz,tango,slowfox,quickstep,samba,rumba,jive,KSIS` | 92 / 100 bajtov |

### Popis po anglicky (2294 / 4 000 znakov)
```
Encore is a diary, routine planner and notebook for competitive Standard and Latin ballroom dancers. After a lesson you save a note, a voice memo or a video and find it with the right figure. Your routines are laid out on the floor, and your KSIS results and trainings are in one place.

WHAT'S IN ENCORE
• Quick capture after a lesson: text, voice or video in a few seconds. Everything is in the Journal.
• Routines on the floor: put figures in order, see where on the floor you dance each one and how many bars the routine takes.
• Figure detail: video, notes (even with a voice memo or video right in the sentence), rhythm and bars. The library has 100 basic figures for all 10 dances, and you can add your own.
• Camera: level, a see-through reference video and a metronome in the dance's tempo. A mirror for practice at home.
• Calendar: trainings, reflections after training and priorities.
• Competitions: your results from KSIS, the Slovak competition system (rounds, judges' crosses, finals), and your history in one place.
• Tools: metronome in bars and beats, AirPlay to a TV.
• Member card in Apple Wallet, quick buttons on the Lock Screen and in Control Center.
• Privacy: Face ID lock, export of your data and account deletion right in the app.

FREE, PLUS AND PREMIUM
Free stays free: Journal and notes, canvas (one routine per dance), figure library, camera, mirror, metronome and KSIS results.
Plus adds: unlimited routines, Top 3 priorities after a lesson, My season, training trends, competition day, cutting an hour-long lesson video into figures, and app appearance.
Premium adds to Plus: compare with a reference (overlay, plumb line, shoulder tilt, corrections) and the figure timeline.

SUBSCRIPTIONS
Plus and Premium are auto-renewable subscriptions (monthly or annual). Payment is charged to your Apple ID when you confirm the purchase. The subscription renews automatically unless you cancel it at least 24 hours before the end of the current period. You manage it in your iPhone Settings under your Apple ID.

Terms of use: https://www.encore-sk.com/terms
Privacy policy: https://www.encore-sk.com/privacy
Support: https://www.encore-sk.com/support

Encore is an independent app and is not affiliated with the Slovak Dance Sport Federation (SZTŠ) or the KSIS system.
```

### Predplatné po anglicky (názov do 30, popis do 45 znakov)
| Produkt | Zobrazovaný názov | Popis |
|---|---|---|
| `com.jakub.encore.sub.plus.monthly` | Encore Plus (Monthly) (21) | Unlimited routines, Top 3, lesson video cut (43) |
| `com.jakub.encore.sub.plus.annual` | Encore Plus (Yearly) (20) | Routines, Top 3, lesson cut, 30% off (36) |
| `com.jakub.encore.sub.premium.monthly` | Encore Premium (Monthly) (24) | Video compare and everything in Plus (36) |
| `com.jakub.encore.sub.premium.annual` | Encore Premium (Yearly) (23) | Compare and everything in Plus, 28% off (39) |

Snímky obrazovky pre angličtinu treba nafotiť z anglickej appky; bez nich ASC ukáže slovenské aj anglicky hovoriacim.

## 3. Snímky obrazovky

- **Povinné:** aspoň 1, najviac 10 na veľkosť. PNG alebo JPEG, bez priehľadnosti (alfa).
- **Veľkosť:** pošli len najväčšiu sadu **iPhone 6,9": 1320 × 2868 px** (na výšku, prípadne 1290 × 2796). Menšie iPhony si ASC zmenší sám, ak je rozhranie rovnaké. iPad netreba (appka je len pre iPhone).
- **Počet:** 6 až 8. Plán, obsah a nápisy sú v `docs/V1_RELEASE_READINESS.md` §3 (plátno, detail figúry, duel, Domov s Denníkom, Kalendár, Súťaže, modul zostavy, kamera so vzorom).
- **Pravidlo 2.3.2:** snímka s funkciou za predplatné musí byť označená. Duel a Porovnanie dostanú štítok **Premium**, Strih lekcie a Moja sezóna štítok **Plus**.
- Skutočné dáta, čas 9:41, bez cudzích osobných údajov (výsledky iných párov z KSIS zakryť) a bez cien (v simulátore sa ceny nenačítajú).
- Video ukážka (App Preview) je voliteľná: 15 až 30 s, do 500 MB, H.264, na iPhone 886 × 1920.
- Podľa správ budú od apríla 2027 povinné aj snímky pre iPhone Duo (skladací). Teraz sa netýka.

## 4. Review: demo účet a poznámky

V ASC → verzia 1.0 → App Review Information: meno, e-mail a telefón kontaktu, **demo účet (e-mail + heslo, nesmie vypršať)** a poznámky. Heslo nikdy nedávaj do gitu.

Demo účet vytvor cez appku (registrácia e-mailom) a daj mi vedieť. Plán Premium mu nastavím ako dar majiteľa (SQL ti najprv ukážem), aby recenzent videl všetky funkcie. Nákup stále otestuje cez sandbox.

Poznámky pre review (po anglicky):

```
Encore is a training diary and routine planner for competitive ballroom dancers (Standard and Latin).

Sign-in: please use the demo account below (e-mail and password). Sign in with Apple and Google are also offered on the sign-in screen.
Demo account: <e-mail> / <password>   (Premium is unlocked on this account so that all features are visible)

In-app purchases: Profile > "Upgrade plan" ("Compare plans" on the Premium demo account) opens the "Membership" screen with Plus and Premium (monthly and annual). Please test purchases with a sandbox account. "Restore purchases" is at the bottom of that screen. Terms of Use and Privacy Policy are linked there and in the app description. The app is in Slovak and English and follows the iPhone language.

Account deletion: Profile > Settings > "Delete account and personal data" (confirmed with Face ID or the device passcode). Data export is in the same place ("Download my data").

Permissions: camera and microphone (recording training videos and voice notes), Photos (videos are saved to an "Encore" album), speech recognition (dictating notes), calendar (optional export of trainings), Face ID (optional app lock).

KSIS: competition results are read from the public pages of the Slovak ballroom competition system (KSIS) that the user opens inside the app and refreshes by tapping a button. Nothing is fetched in the background. Encore is independent and not affiliated with KSIS or the federation.

An owner console exists in the app but is visible only to the owner account (server-checked), so it is not available to reviewers.

Support: support@encore-sk.com
```

## 5. Predplatné v ASC (kontrola)

| Čo | Hodnota |
|---|---|
| Skupina | jedna skupina, 4 produkty |
| ID produktov | `com.jakub.encore.sub.plus.monthly`, `.plus.annual`, `.premium.monthly`, `.premium.annual` (v appke presne tie isté) |
| Úrovne | Premium = úroveň 1 (vyššia), Plus = úroveň 2 |
| Ceny v základnej krajine | 5,99 / 49,99 € a 14,99 / 129,99 € |
| Každý produkt | zobrazovaný názov a popis po slovensky, snímka paywallu pre review, stav **Ready to Submit** |
| Family Sharing | vypnuté (ak ho raz zapneš, nedá sa vypnúť) |
| Odoslanie | prvé predplatné ide spolu s verziou 1.0: na stránke verzie v časti „In-App Purchases and Subscriptions“ ich pridaj k verzii |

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
5. **Sandbox test nákupov** na iPhone (tabuľka nižšie).
6. **Skúška na iPhone:** zámok Face ID a prepínač appiek, metronóm pri zamknutom telefóne (inak treba odstrániť režim audio na pozadí, pravidlo 2.5.4), kamera bez mikrofónu, lietadlový režim a pásik „Bez internetu“, KSIS „Aktualizovať“, Wallet.
7. **Web:** `/privacy`, `/terms`, `/support`, `/delete-account`, `/add/…` a `apple-app-site-association` sú živé (overené 25. 11.). **Odkazy `/quick/<akcia>` dávajú 404** (web, Antigravity): s nainštalovanou appkou ich otvorí appka, bez nej by človek videl chybu.
8. Pri odoslaní zvoľ **Manually release**.

### Sandbox test nákupov (TestFlight)
V sandboxe sa mesačné predplatné obnovuje každých 5 minút (ročné každú hodinu) najviac 6-krát a potom skončí, takže skúšku konca predplatného vidíš za pol hodiny.

| # | Čo skúsiť | Má sa stať |
|---|---|---|
| 1 | Kúpiť Plus mesačne | okno nákupu s nápisom Sandbox, potom plán Plus a zavretý paywall |
| 2 | Z Plus mesačne na Premium | hneď Premium |
| 3 | Z mesačného na ročné (rovnaký plán) | paywall to ponúkne |
| 4 | Zavrieť okno nákupu krížikom | bez správy a bez zmeny |
| 5 | Rýchle dvojité ťuknutie na „Pokračovať“ | jeden nákup |
| 6 | Obnoviť nákupy po preinštalovaní | „Nákupy sa obnovili. Máš plán …“ |
| 7 | Počkať na koniec predplatného (6 obnovení) a vrátiť sa do appky | Free; zostavy nad limit ostanú, nová nejde |
| 8 | Lietadlový režim po nákupe | plán ostane |
| 9 | Appka zabitá počas nákupu | po štarte je plán správny |
| 10 | Odhlásiť sa a prihlásiť iným účtom na tom istom iPhone | plán sa riadi Apple ID, nie účtom v Encore (zámer v1) |

## 8. Riziká pri review

- **KSIS (pravidlo 5.2.2, služba tretej strany):** nemáš písomný súhlas zväzu. Zmierňuje to, že appka nič nečíta na pozadí a číta len stránku, ktorú používateľ sám otvorí. Veta o nezávislosti v popise a vysvetlenie v poznámkach pre review to podporujú. E-mail zväzu je pripravený v `docs/KSIS_SZTS_EMAIL.md`.
- **Obsah predplatného (2.3.2, 3.1.2):** snímky s Plus a Premium funkciami musia byť označené, paywall to spĺňa (ceny z App Store, obnova, zrušenie, odkazy, Obnoviť nákupy).
- **Prázdny paywall:** ak produkty v ASC nie sú Ready to Submit alebo majú iné ID, paywall ukáže „…“ a recenzent nič nekúpi (pravidlo 2.1). ID sa musia zhodovať presne.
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
