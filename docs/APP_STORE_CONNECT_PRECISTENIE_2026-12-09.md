# App Store Connect: čistenie pred review, appka zadarmo (9. 12. 2026)

Návod krok za krokom, ako pripraviť App Store Connect (ASC), aby sa verzia 1.0 poslala na review ako appka celá zadarmo.
**Tvoj ASC účet nevidím**, takže pri každom kroku stojí, čo tam máš vidieť. Kde si nie som istý, je poznámka „over v ASC“.

👤 robíš ty v ASC · 🧑‍💻 robím ja v kóde (po tvojom áno) · 🌐 robí Antigravity na webe · ✅ nič netreba

## Stav 13. 12. 2026 (čo ešte bráni odoslaniu)

| Vec | Stav 13. 12. | Kto |
|---|---|---|
| **Build** | **602** nahraný 13. 12. (všetko z 11. a 12. 12. vrátane animácií Súťaží a Kalendára). Vyber ho v §9. Na skutočnom iPhone neskúšaný. | ✅ / 👤 test |
| **Web** | Ešte **nie je opravený**. Živé stránky 13. 12.: `/` má Cenník, Plus a Premium, 49,99 € a 129,99 €, „Navždy zadarmo“, „Áno, navždy“; `/terms` bod 2 o predplatnom; `/privacy` „predplatné a platby spracúva Apple cez StoreKit“; `/support` a `/delete-account` „Predplatné zrušíš v Nastaveniach…“ (`/delete-account` v tabuľke §1 chýbal). | 🌐 |
| **Snímky obrazovky** | Neexistujú (v `Encore-promo/out/appstore` je len široký obrázok z §9 listingu). Bez aspoň jednej snímky ASC verziu neodošle. | 👤 + 🧑‍💻 |
| **Demo účet** | Neviem, či existuje. Treba overený e-mail, heslo bez expirácie a pár ukážkových dát. | 👤 |
| **Appka** | Overené v kóde 13. 12.: v 1 869 textoch nie je predplatné, cena ani „navždy“; povolenia (kamera, mikrofón, Fotky, reč, kalendár, Face ID) majú text SK aj EN; verzia 1.0; `ITSAppUsesNonExemptEncryption = false`; audio na pozadí len pre metronóm; v Prepojeniach je „Zablokovať“ aj „Nahlásiť používateľa“; v Nastaveniach „Zmazať účet a osobné dáta“ a „Stiahnuť moje dáta“. 500 testov prešlo. | ✅ |
| **Vekové hodnotenie** | Nové otázky (Shared Location, Dating) treba vyplniť najneskôr do 12. 1. 2027 (§6). | 👤 |

Web na `/privacy` uvádza PostHog „len pre webovú stránku, appka žiadnu analytiku nemá“. To sedí s appkou (App Privacy v §8 ostáva bez analytiky).

Podklady: `docs/APP_STORE_LISTING_V1.md` (hotové texty a anglické poznámky pre review), `docs/ZADARMO_WEB_A_APP_STORE_2026-12-08.md`
(zmeny webu a zmluvných textov), Apple stránky prečítané 9. 12. (odkazy na konci).

## Poradie (najkratšie)

1. 🌐 **Web**: stránky, na ktoré ASC odkazuje, ešte hovoria o Plus, Premium a cenách. Zmeniť pred odoslaním (§1).
2. ✅ **Appka**: Podmienky už hovoria, že je zadarmo, a sú v novom builde (§2).
3. 👤 **Skúška na skutočnom iPhone** (§3).
4. 👤 **ASC**: zmluvy a DSA (§4), predplatné nechať a nepripájať (§5), informácie o appke (§6), cena a dostupnosť (§7),
   súkromie (§8), stránka verzie 1.0 (§9), informácie pre review (§10), odoslanie (§11).
5. 👤 **Počas review** Supabase zadarmo nesmie zaspať (§12).

## 1. Web ešte hovorí o predplatnom 🌐

Overené 9. 12. na živých stránkach (čítané z internetu, nie z kódu):

| Stránka | Čo tam ešte je |
|---|---|
| `encore-sk.com` (Marketing URL) | sekcia „ČLENSTVO A CENNÍK“ s Plus a Premium (49,99 € a 129,99 € ročne), „Predplatné sa obnovuje automaticky“, „Navždy zadarmo“, „Free ti ostane navždy“, „Áno, navždy“, „Plus a Premium voliteľne“ |
| `/terms` | „voliteľné prémiové balíky s automatickým obnovovaním“, Plus a Premium, „Predplatné sa automaticky obnovuje“ |
| `/privacy` | „predplatné a platby spracúva výhradne Apple cez StoreKit“ |
| `/support` | „Predplatné zrušíš v Nastaveniach iPhonu…“ |

**Prečo na tom záleží:** recenzent otvorí Marketing URL, Support URL a Privacy URL zo stránky appky. Uvidí ceny predplatného,
ktoré v appke nie sú, a Apple chce, aby metadáta zodpovedali appke (pravidlo 2.3). „Navždy zadarmo“ je navyše sľub, ktorý
si 8. 12. vylúčil.

**Čo s tým:** Antigravity vykoná tabuľku v `docs/ZADARMO_WEB_A_APP_STORE_2026-12-08.md` §1 (10 riadkov) a texty A až D z §3.
Nič nové sa vymýšľať nemusí. Do `web/` nezasahujem.
**Kontrola po nasadení** (Vercel nasadzuje po každom pushi do main): otvor štyri stránky a hľadaj slová Plus, Premium,
predplatné, cenník, navždy, forever. Nemá ostať ani jedno.

## 2. Appka: predplatné v nej už nie je ✅

Overené v kóde 10. 12.:
- ✅ StoreKit, produkty ani konfigurácia `.storekit` v appke ani vo widgete nie sú.
- ✅ **Podmienky v appke** (`Encore/Profile/LegalComplianceView.swift`): §4 je „4. Cena“ („Encore je zadarmo. Aplikácia
  neobsahuje nákupy ani predplatné.“), bod o VIP licenciách je zmazaný, z bodu o blokovaní účtu je preč veta o refundácii
  predplatného a body sú prečíslované (po anglicky tiež). Podmienky na webe majú povedať to isté (§1).
- Ostatné texty o pláne som v katalógu nenašiel (zhody ako „Nemusíš mať plán“ sú o tréningu).

**Build:** po odoslaní na review sa build bez novej verzie recenzie nedá vymeniť, preto ho vyber až keď je hotové všetko,
čo má v ňom byť. TestFlight **580** už má nové Podmienky aj úsporu dát zo Súťaží; pribudnúť môžu len opravy z iPhone testov.

## 3. Skúška na skutočnom iPhone 👤

Recenzent robí presne toto, tak to skús pred ním (z `docs/V1_LAUNCH_CHECKLIST.md` §F, skrátené):
1. Čistá inštalácia z TestFlightu. Registrácia e-mailom (príde potvrdzovací e-mail?), prihlásenie cez **Apple s novým
   Apple ID** (vytvorí sa nový účet; recenzent ho môže použiť) aj cez Google.
2. Prejsť všetky štyri záložky, Nástroje, Vzhľad, strih lekcie, porovnanie videa a súťažný deň: **nikde zámok, odznak ani
   okno s cenami**.
3. **Metronóm pri zamknutom telefóne.** `Info.plist` má režim na pozadí „audio“ (pravidlo 2.5.4). Ak by pri zamknutí nehral,
   režim treba vyhodiť, inak review zamietne.
4. Kamera a zrkadlo (zmeny z 9. 12. na iPhone ešte neboli), zámok Face ID, karta vo Wallet, KSIS „Aktualizovať“,
   lietadlový režim.
5. Zmazanie účtu a stiahnutie dát.

## 4. Business: zmluvy a DSA 👤

ASC → **Business** (hore) → karta **Agreements**.
- **Zmluva Paid Apps, banka, daňový formulár:** appka zadarmo ich nepotrebuje. Poznámky z 28. 10. hovoria, že sú hotové:
  nič nemeň ani nemaž.
- Ak ASC ukazuje pás o novom znení zmluvy od Apple (Developer Program License Agreement), prijmi ho, inak sa nedá publikovať.
- **DSA (Digital Services Act).** Každý vývojár musí vyhlásiť, či je „obchodník“, aj keby v EÚ nedistribuoval (Apple, 9. 12.).
  Kde: Business → Agreements → časť Compliance → pri „Digital Services Act“ tlačidlo „Complete Compliance Requirements“
  (môže Account Holder alebo Admin). Pre jednu appku: Apps → Encore → General → App Compliance → Digital Services Act → Edit.
  - „This is a trader account“: na stránke appky v EÚ, teda aj na Slovensku, uvidí každý tvoju **adresu alebo P.O. Box,
    telefón a e-mail**.
  - „This is not a trader account“: nezverejní sa nič.
  - Apple píše, že hobbyista bez úmyslu zarábať „pravdepodobne nie je obchodník“, ale rozhodnúť to za teba nevie a ja to
    právne rozhodnúť nemôžem. Poznámky z 28. 10. hovoria, že je to vyplnené („nechať“).
  - **Môj tip:** právne vyhlásenie tesne pred review nemeň. Len skontroluj, že všetko, čo je vyplnené, chceš mať verejne
    (adresa alebo P.O. Box, telefón, e-mail). Rozhodni s účtovníkom pri téme dane, najmä skôr než sa platby vrátia.

## 5. Predplatné: nechať a nepripájať 👤

Ľavé menu appky → **Subscriptions** (v novších ASC pod Monetization; názov sa mení, over v ASC).
1. Skupinu „Encore“ a 4 produkty (`com.jakub.encore.sub.plus.monthly`, `.plus.annual`, `.premium.monthly`, `.premium.annual`)
   **nemaž**. ID sa po zmazaní nedajú použiť znova (už raz sa zmazali, `docs/V1_REMAINING_WORK.md` §2) a keď sa platby
   vrátia, pôjdu pod tými istými ID.
2. Ak sú v stave „Ready to Submit“ alebo „Missing Metadata“, **nechaj ich**. Podľa Apple sa na review posiela len to, čo je
   v tom istom koncepte odoslania (Draft Submission) ako verzia appky. Od 15. 7. 2026 sa dá produkt poslať aj priamo
   tlačidlom „Add for Review“ v časti Subscriptions. Ak bol takto niektorý produkt pridaný, môže v koncepte visieť.
3. Na stránke verzie 1.0 sa sekcia „In-App Purchases and Subscriptions“ ukáže, keď je nejaký produkt „Ready to Submit“.
   **Nič tam nepridávaj.**
4. Apps → Encore → General → App Information → „URL for App Store Server Notifications“: **prázdne**. Appka nemá nákupy
   a Apple to pole chce len pri appke s nákupmi. Ak tam je adresa na starú serverovú funkciu, zmaž ju.
5. Users and Access → Integrations → kľúč In-App Purchase (.p8): ak existuje, neruš (platby sa vrátia), len nesmie byť v gite
   ani v appke.

Že nepripojené predplatné review nezdrží, Apple na prečítaných stránkach nepíše výslovne. Vychádzam z toho, že sa
posudzuje len to, čo je v koncepte odoslania. Ak ASC pri odoslaní ohlási chybu o predplatnom, pošli mi presný text.

## 6. Informácie o appke 👤

Apps → Encore → General → **App Information**.
- Názov „Encore Dance“, podtitul, kategórie Sports a Health & Fitness: už rozhodnuté (`APP_STORE_LISTING_V1.md` §2).
- **Content Rights** („obsahuje appka obsah tretej strany?“). Áno: výsledky pochádzajú z KSIS, zo stránky, ktorú používateľ
  sám otvorí v appke. Je to tvoje vyhlásenie voči Apple. Písomný súhlas zväzu nemáš (pravidlo 5.2.2, riziko opísané v
  `APP_STORE_LISTING_V1.md` §8). **Môj tip:** pošli zväzu e-mail pred odoslaním (hotový text v `docs/KSIS_SZTS_EMAIL.md`).
  Odpoveď čakať nemusíš, ale máš stopu, že si sa pýtal. Toto nie je právna rada.
- **Age Rating** → Edit. Od novembra 2026 pribudli dve otázky: **„Shared Location“** (appka zdieľa polohu s inou osobou) a
  **„Dating and Relationships“** (zoznamovacie funkcie medzi skutočnými ľuďmi). Treba ich vyplniť pri odoslaní verzie,
  najneskôr do **12. 1. 2027**.
  - Shared Location: **nie**. V appke nie je žiadny kód polohy a `Info.plist` nemá kľúč polohy.
  - Dating and Relationships: podľa môjho čítania **nie**. Prepojenia sú tanečný partner a tréner so zverencom, nie
    zoznamovanie. Presné znenie definície ukáže ASC pri otázke, tak ju prečítaj a odpovedz podľa nej.
  - Ak ASC ukáže aj nezodpovedané otázky o sociálnych funkciách (pribudli 9. 7. 2026), odpovedz. Odpovede z 28. 10. o obsahu
    od používateľov a o vyhľadávaní tanečníkov musia sedieť s Prepojeniami. Hodnotenie vypočíta Apple.
- **Privacy Policy URL:** `https://www.encore-sk.com/privacy` (až po oprave webu, §1).
- **License Agreement:** štandardná Apple EULA stačí, vlastné Podmienky sú na `/terms` a v popise.
- **DSA:** pozri §4. Čína: odškrtnutá krajina, ICP netreba (od 16. 11. 2026 je ICP na novej stránke App Compliance).

## 7. Cena a dostupnosť 👤

Apps → Encore → **Pricing and Availability**.
- Cena: **Free**. Bez budúcich zmien ceny a bez predobjednávky.
- Krajiny: podľa teba. **China mainland odškrtni** (vyžaduje ICP).
- Mac (Apple silicon) a Apple Vision Pro: **vypnuté**. Build je len pre iPhone (`TARGETED_DEVICE_FAMILY = 1`, Mac Catalyst,
  „Designed for iPhone on Mac“ aj visionOS sú vypnuté; skontrolované v projekte 9. 12.). Preto netreba snímky pre iPad.
- Tax category: nechaj predvolené.

## 8. App Privacy 👤

Apps → Encore → **App Privacy** (údaje z `Encore/PrivacyInfo.xcprivacy`, 9. 12.). Pri každom type: **prepojené s
používateľom: áno · na sledovanie: nie · účel: App Functionality**.

| Skupina | Typ |
|---|---|
| Contact Info | Email Address, Name |
| Identifiers | User ID |
| User Content | Audio Data, Other User Content |
| Other Data | Other Data Types |

- **Nezaškrtávaj** Purchases (appka nemá nákupy; ak tam ostalo zo starých čias, odškrtni), Location, Photos or Videos
  (videá ostávajú vo Fotkách), Diagnostics, Usage Data, Device ID. Tracking: nie (bez reklamy a analytiky).
- Po úprave stlač **Publish**.

## 9. Stránka verzie 1.0 👤

Apps → Encore → iOS App → **1.0 Prepare for Submission**.
- **Texty:** skopíruj z `APP_STORE_LISTING_V1.md` §2 (slovenčina) a §2b (angličtina, pridaj jazyk English (U.S.)). Prejdi každé
  pole a hľadaj starý text: Plus, Premium, predplatné, cena, €, navždy. Popis ani promo text plán ani cenu nespomínajú.
- **Snímky:** aspoň jedna sada pre iPhone, najviac 10, PNG alebo JPEG **bez priehľadnosti** (ASC ich odmieta od 8. 7. 2026).
  Náš plán je veľký displej 1320 × 2868 (alebo 1290 × 2796). Stránka Apple uvádza ako povinnú sadu „iPhone with Dynamic
  Island“ 1206 × 2622 alebo 1179 × 2556: ASC pri nahrávaní napíše presný rozmer, ak je zlý (over v ASC). **Vymeň snímky z čias
  platieb** (štítky Plus a Premium, okno s cenami). Obsah snímok: `docs/V1_RELEASE_READINESS.md` §3.
- Support URL `https://www.encore-sk.com/support`, Marketing URL `https://www.encore-sk.com`, Copyright „2026 Jakub Kalina“,
  Version Release: **Manually release**.
- Univerzálny obrázok 5244 × 2950 (hlavička a hľadanie) je hotový a nepovinný (`APP_STORE_LISTING_V1.md` §9).
- **Build:** Add Build, vyber spracovaný (§2). „Missing Compliance“ sa nemá objaviť: `ITSAppUsesNonExemptEncryption = false`.

## 10. Informácie pre review 👤

Sekcia **App Review Information** na stránke verzie.
- Kontakt: meno, e-mail a **telefón v medzinárodnom tvare** (+421…). Od 19. 8. 2026 ASC neprijme číslo bez predvoľby.
- **Sign-in required: zapni a daj demo účet** (e-mail + heslo, e-mail overený, heslo nesmie vypršať). Vyskúšaj ho na čistom
  iPhone. Heslo nedávaj do gitu ani do chatu. Aby Súťaže nebolo prázdne, daj účtu pár ukážkových dát (zostava, poznámka,
  výsledky vlastného páru cez KSIS, ak ti to nevadí; sú verejné).
- **Notes** (anglicky): text z `APP_STORE_LISTING_V1.md` §4 a doplň dva odseky:
  ```
  Background audio: used only by the metronome (a looped click track) so the beat keeps going when the screen locks during practice.

  User safety: connections are made by invite code or QR. In Profile > Connections every connection has "Block" and "Report user".
  ```
  Odsek o nákupoch tam už nie je a „demo účet na Premium“ netreba: všetci majú všetko.
- Príloha je nepovinná (napríklad minútová nahrávka KSIS „Aktualizovať“ pre pravidlo 5.2.2).

## 11. Odoslanie 👤

1. Na stránke verzie **Add for Review**. Skontroluj koncept odoslania: má obsahovať len **iOS App Version 1.0**, nie žiadne
   predplatné ani nákup.
2. Otázky pri odoslaní: Advertising Identifier (IDFA) **nie** (bez reklamy a sledovania); Export Compliance už rieši
   `Info.plist` (ak ASC pýta: len štandardné HTTPS); Content Rights podľa §6.
3. Release: **Manually release**. Odošli a sleduj e-mail a Resolution Center. Review trvá zvyčajne 1 až 3 dni.

## 12. Počas review: Supabase zadarmo 👤

- Projekt sa **uspí po 7 dňoch nízkej aktivity**. Počas review appku aspoň raz denne otvor prihlásený. Upozornenie príde
  e-mailom a obnoviť sa dá do 90 dní z dashboardu, ale ak by spal počas review, appka nefunguje a review zamietne.
- Bezplatný plán nemá stiahnuteľné zálohy: **počas review nerob v databáze nič riskantné**.
- Registrácia e-mailom posiela potvrdzovací e-mail a bezplatný plán ich pustí len 30 za hodinu. Demo účet má e-mail overený,
  recenzent teda nič nečaká.
- Pro (zálohy, bez uspávania, ochrana pred uniknutými heslami, väčšie limity) ostáva, kým nebudú peniaze (rozhodnutie 9. 12.).
  Úspora dát zo Súťaží (§2) posúva prvý limit bezplatného plánu podľa môjho odhadu z asi 500 na 2 500 až 3 800 aktívnych
  súťažiacich (potom je na rade databáza: 500 MB, asi 3 000 používateľov). Skutočné čísla ukáže len Supabase → Usage.

## 13. Čo neviem

- Neviem, čo je v ASC už vyplnené (DSA, Content Rights, snímky, demo účet, koncept odoslania).
- Časti Apple stránok (DSA, snímky, povinné polia) čítal pomocník a sú zo zhrnutia, nie doslovne: preto „over v ASC“.
- Či je web už upravený: skontroluj podľa §1.
- Nič z toho nebolo skúšané na skutočnom iPhone.

## Zdroje (Apple, čítané 9. 12. 2026)
- [Zmeny v App Store Connect](https://developer.apple.com/help/app-store-connect/release-notes/)
- [Nové deskriptory veku](https://developer.apple.com/news/?id=yxkh08us)
- [DSA: požiadavky na obchodníkov](https://developer.apple.com/help/app-store-connect/manage-compliance-information/manage-european-union-digital-services-act-trader-requirements/)
- [Odoslanie In-App Purchase](https://developer.apple.com/help/app-store-connect/manage-submissions-to-app-review/submit-an-in-app-purchase/)
- [Povinné polia](https://developer.apple.com/help/app-store-connect/reference/app-information/required-localizable-and-editable-properties)
- [Rozmery snímok](https://developer.apple.com/help/app-store-connect/reference/app-information/screenshot-specifications)
