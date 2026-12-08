# Appka zadarmo: čo zmeniť na webe, v appke a v App Store (8. 12. 2026)

Pre Antigravity (web) a pre teba (App Store Connect, ASC). Podklad: `docs/ZADARMO_NAVRH_2026-12-07.md`.
**`web/` som len čítal, nič som tam nezmenil.** Čísla riadkov sú z 8. 12. a môžu sa posunúť.

**Pravidlo pre všetky texty:** píš len „zadarmo“ / „free“, nikdy „navždy zadarmo“ / „free forever“ (rozhodnuté 8. 12.).
Dnes web hovorí „navždy“ / „forever“ v riadkoch 1, 2, 3 a 5 tabuľky nižšie; to treba zmeniť, aj keby sa nič iné nemenilo.

## 1. Web (`web/src/…`)

| # | Súbor a riadky | Dnes | Čo s tým |
|---|---|---|---|
| 1 | `components/landing/PricingSection.tsx` (celý súbor), vložený v `HomePageClient.tsx:488`, import na `:14` | sekcia „ČLENSTVO A CENNÍK“: karty Free, Plus, Premium, ceny, „Free ti ostane navždy…“, text o automatickom obnovení | zmazať sekciu aj jej vloženie; ak chceš ostať s malým blokom, text **A** |
| 2 | `lib/site.ts:29–125` (plány), `:2` (komentár o paywalle v iOS) | Free „Navždy zadarmo“, Plus 5,99 / 49,99 €, Premium 14,99 / 129,99 € | zmazať plány aj komentár |
| 3 | `lib/site.ts:155–156` a `:190–191` (FAQ) | „Áno, navždy. Free obsahuje… Plus a Premium pridávajú…“ | text **B** |
| 4 | `lib/site.ts:159–160` a `:194–195` (FAQ) | „Ako zruším predplatné?“ | zmazať otázku |
| 5 | `components/landing/HomePageClient.tsx:235` (EN) a `:353` | „Free forever.“ a „Zadarmo pre iPhone · Plus a Premium voliteľne“ / „Free for iPhone · Optional Plus & Premium“ | „Free.“ a „Zadarmo pre iPhone“ / „Free for iPhone“ |
| 6 | `components/landing/LandingNavbar.tsx:15,22` a `LandingFooter.tsx:13,19` | odkaz `/#cennik` „Cenník“ / „Pricing“ | zmazať odkaz (sekcia sa nebude volať cenník) |
| 7 | `app/terms/TermsPageClient.tsx` EN `:52–66`, SK `:162–176` | „2. Predplatné a In-App platby (Apple StoreKit)“: fakturácia, obnovovanie, zrušenie, vrátenie peňazí | text **C** |
| 8 | `app/privacy/PrivacyPageClient.tsx` EN `:111`, `:118`, SK `:253`, `:260` | „predplatné a platby spracúva výhradne Apple cez StoreKit“ | text **D** |
| 9 | `app/support/SupportPageClient.tsx:24–25` a `:42–43` | „Ako zmažem účet alebo zruším predplatné?“ | „Ako zmažem účet?“ a odpoveď bez poslednej vety o predplatnom |
| 10 | `app/delete-account/DeleteAccountPageClient.tsx:100–108` | poznámka, že zmazanie účtu neruší predplatné v Apple ID | zmazať poznámku |

Bez zmeny: `components/landing/DownloadCTA.tsx:24–25` („Zadarmo pre iPhone…“) aj `HomePageClient.tsx:230` („Zadarmo.“).
Wallet: v `Encore/Profile/AppleWalletPassManager.swift` ani v `supabase/functions` som slovo o pláne nenašiel (hľadané 8. 12.).
Kartu samotnú vyrába služba mimo týchto priečinkov; ak jej text plán uvádza, treba ho zmeniť tam.

## 2. Appka: čo ešte čaká na tvoje áno

Texty zmlúv nemením bez teba. Majú byť rovnaké ako na webe (riadok 7).

- `Encore/Profile/LegalComplianceView.swift:180–181`, „4. Predplatné a In-App platby“ → „4. Cena“ s textom **C**.
- `Encore/Profile/LegalComplianceView.swift:184–185`, „5. Bezplatné VIP licencie a dary“: veta o udeľovaní prémiovej
  licencie stratila zmysel, keď majú všetci všetko → zmazať a prečíslovať ďalšie body. Dá sa to vrátiť z gitu.
- Znenia v String Catalogu (SK aj EN) idú spolu s kódom, jeden commit.

## 3. Navrhnuté texty

Všetko sú návrhy. Zmluvné texty (C, D) odporúčam ukázať právnikovi (`docs/V1_LAUNCH_CHECKLIST.md` D8).

**A. Malý blok namiesto cenníka (nepovinné)**
- SK: nadpis „ZADARMO“, text „Encore je zadarmo. Účet si vytvoríš za minútu a všetko v appke je otvorené.“
- EN: heading “FREE”, text “Encore is free. Create your account in a minute and everything in the app is open.”

**B. FAQ „Môžem Encore používať zadarmo?“**
- SK: „Áno. Encore je zadarmo a všetko v appke je otvorené: zostavy, poznámky, kalendár, výsledky z KSIS aj nástroje na video.“
- EN: “Yes. Encore is free and everything in the app is open: routines, notes, calendar, KSIS results and the video tools.”

Nespomínam kópiu zostavy cez QR z dnešného textu: neoveril som, že v 1.0 funguje.

**C. Zmluvné podmienky, bod 2 (SK aj EN), v appke bod 4**
- SK: „2. Cena“ / „Encore je zadarmo. Aplikácia neobsahuje nákupy ani predplatné.“
- EN: “2. Price” / “Encore is free. The app has no purchases or subscriptions.”

**D. Zásady súkromia**
- SK `:253`: vynechať zátvorku „(predplatné a platby spracúva výhradne Apple cez StoreKit v App Store; Encore nemá prístup k
  platobným kartám)“. Zvyšok vety („neukladá… údaje o nákupoch a platbách“) ostane pravdivý.
- SK `:260`: „prihlásenie cez Apple alebo Google, ak si ho zvolíte.“ (bez časti o platbách predplatného)
- EN `:111` a `:118`: to isté (vynechať zátvorku o StoreKit, vynechať „; subscription billing exclusively via Apple (App Store)“).
- Pozor: vety o súkromí v appke čakajú na tvoje áno (poznámka z 1. 12.). Web a appka majú povedať to isté.

## 4. App Store Connect (na tebe)

Neviem, čo v ASC už je (nevidím tvoj účet). Poznámky z 28. 10. hovoria, že 4 predplatné a zmluva Paid Apps už existujú.

- **Cena:** Free. K verzii 1.0 nepripájať žiadne predplatné. Existujúce produkty ani skupinu **nemazať**: ID sa po zmazaní
  nedajú znova použiť (`docs/V1_REMAINING_WORK.md` §2). Nepripojené ostanú a keď sa platby vrátia, použijú sa.
  Že nepripojené predplatné recenziu nezdrží, vychádza z mojich poznatkov, neoveril som to.
- **Zmluva Paid Apps, banka, daňový formulár:** pri bezplatnej appke ich netreba, kým nepríde prvý príjem. Aj to je z mojich
  poznatkov. **DSA (stav obchodníka):** či sa ho týka aj bezplatná appka, som neoveril; nechať ako otvorenú otázku do kontroly v ASC.
- **Texty stránky:** `docs/APP_STORE_LISTING_V1.md` je prepísaný: bez Plus, Premium, cien a predplatného. V popise
  nie je ani slovo „zadarmo“: cenu ukáže App Store sám a text tak nezostarne, keď sa raz zmení.
- **Poznámky pre review:** odsek o nákupoch odpadol; demo účet netreba nastavovať na Premium, všetci majú všetko.
- **Snímky obrazovky:** štítky Plus a Premium netreba (pravidlo 2.3.2 sa týkalo len funkcií za predplatné).
- **App Privacy:** tabuľka ostáva rovnaká, nákupy nezbierame.
- **Prílohy a testy:** sandbox test nákupov odpadá.

## 5. Keď sa platby raz vrátia

Zapnutie nie je prepínač v ASC. Je to nová verzia appky cez App Review, s produktmi v ASC, kódom platieb (vráti sa zo značky
`payments-before-free-2026-12-07` v gite a zladí sa s vtedajšou appkou), novými textami na webe a v ASC. Kto dnes má všetko zadarmo, by niečo
stratil, preto sa dnes nesľubuje „navždy“. Čo ostane zadarmo, sa rozhodne až vtedy.
