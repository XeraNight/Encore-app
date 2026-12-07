# Appka celá zadarmo: návrh na schválenie (7. 12. 2026)

> Stav: **návrh, čaká na tvoje áno.** Nič z toho nie je v kóde. Podľa CLAUDE.md (viac ako 2 súbory) najprv osnova, potom kód.
> Podklad: prečítaný kód (`Subscriptions/`, `AppFeatures`, 19 súborov s kontrolou plánu), migrácie a `web/` len na čítanie.

## 1. Čo uvidí tanečník

- Všetci majú všetko, čo je dnes v Plus a Premium: neobmedzené zostavy na tanec, Top 3 po lekcii, Moju sezónu a vývoj,
  súťažný deň, strih lekcie na figúry, vzhľad (ikony, motívy, rámiky), porovnanie videa so vzorom a časovú os figúry.
- Nikde zámok, odznak PLUS/PREMIUM, okno s cenami ani karta ČLENSTVO v Profile.
- Kto už má Plus alebo Premium (testeri, dar od teba), nevidí žiadnu zmenu. Okno „Odomklo sa ti“ sa nikomu neukáže.
- Nikomu sa nič neberie.

## 2. Čo sa nemení

- **Server, schéma, RLS, migrácie: žiadna zmena.** Limity Plus a Premium sú len v appke (napr. „1 zostava na tanec“
  je kontrola v `SubscriptionManager.canCreateRoutine`, server ju nepozná). Na serveri sú plánom viazané len kvóta zdieľaných
  videí a kľúče pre trénera, a obe veci sú už vypnuté (`AppFeatures.sharedVideos`, `AppFeatures.coachTools` = false).
- Tabuľka `user_entitlements`, konzola vlastníka (udelenie plánu) a StoreKit kód ostanú, len spia.
- Náklady: bezplatný plán Supabase vydrží, lebo drahé veci (videá v cloude, živé zostavy s partnerom, tréneri) sú vypnuté
  a bez nového rozhodnutia sa nezapnú. Čítanie KSIS má limit na server (`ksis-limit`).

## 3. Ako (môj návrh: „spiace platby“)

Rovnaký vzor ako `coachTools`: v `AppFeatures` pribudne `paidPlans = false`. Kód, tabuľky a serverové funkcie ostanú.
Zapnutie by bola nová verzia cez App Review (App Review 2.3.1: nič sa nezapína zo servera).

Pri `false`:
1. `SubscriptionManager` sa nepýta StoreKitu ani servera na plán (žiadne `loadProducts`, žiadne počúvanie transakcií,
   žiadne volanie „aký mám plán“): sieť len keď má dôvod.
2. Kontroly plánu (dnes `currentTier >= .plus` a `>= .premium`, `canCreateRoutine` a spol.: 19 kontrol v 19 súboroch)
   dostanú **jednu spoločnú odpoveď** „odomknuté“, nie 19 samostatných úprav. Zámky a odznaky tak zmiznú samy.
3. Nedostupné zo všetkých vstupov: `SubscriptionPaywallView`, „Odomklo sa ti“ (`UnlockedPlanSheet` a jeho spúšťač v
   `MainTabView`), karta ČLENSTVO v Profile, „Obnoviť nákupy“, „Zmeniť alebo zrušiť“.
4. Texty: 44 reťazcov spomína Plus, Premium, plán alebo nákup (napr. „Free ti ostane navždy…“, „Vo Free máš 1 zostavu na
   tanec“, „Karmín a profilovka bez rámika sú zadarmo, ostatné sú v Plus“). Tie, čo sa už nikdy neukážu, sa zmažú aj z
   katalógu (SK aj EN); tie, čo sa ukážu, dostanú nové znenie.
5. Testy: logika plánov (`EntitlementTests`, `SubscriptionRefreshTests`, `PlanLimitTests`…) ostáva, pribudne test, že
   pri `paidPlans = false` je všetko odomknuté a nič sa nepýta StoreKitu.

## 4. Čo mimo kódu (nerobím, len pripravím)

- **Web** (`web/`, rieši Antigravity): `PricingSection.tsx`, `TermsPageClient.tsx` (§4 Predplatné a In-App platby),
  `PrivacyPageClient.tsx`, `site.ts`, pätičky a navigácia. Pripravím text na výmenu, do `web/` nezasahujem.
- **App Store Connect:** cena Free, žiadne predplatné ani skupina predplatného (ak si ju už vytvoril, nechať neodoslanú).
  Bez platieb odpadá Paid Apps Agreement, banka aj daňový formulár, kým nepríde prvý príjem.
- **Dokumenty:** `docs/V1_PAYWALL_FEATURES_PLAN.md`, `V1_RELEASE_READINESS.md`, `APP_STORE_LISTING_V1.md`,
  `LEGAL_AND_COMPLIANCE_CHECKLIST.md`, `app.md` a riadok „Plans are Free, Plus and Premium“ v CLAUDE.md. Obsahovo prepíšem
  až po schválení.
- Poznámka „Dane a výnos“ v trezore: bez predaja nie je príjem z Apple, otázka živnosti sa presúva na prvý príjem.

## 5. Poradie práce po schválení (jeden commit na krok, build po každom)

1. `AppFeatures.paidPlans = false` + jedna spoločná odpoveď + test.
2. Skryť vstupy: Profile karta, paywall, „Odomklo sa ti“, obnoviť nákupy, správa predplatného.
3. Vyčistiť texty a katalóg (SK, EN).
4. Dokumenty a CLAUDE.md.
5. Zoznam miest na webe a text pre Antigravity.

## 6. Čo potrebujem rozhodnúť od teba

1. **Spiace platby (môj tip) alebo zmazať kód platieb.** Tanečník nevidí rozdiel. Rozdiel je neskôr: spiace = zapnutie je
   prepínač a nová verzia, zmazané = platby sa píšu nanovo. Zmazať je väčší zásah (~30 súborov).
2. **Čo sľúbiš do budúcnosti.** Ak neskôr pribudne platená vec, tí, čo majú všetko zadarmo, by o niečo prišli. Môj tip:
   dnes nikde nepísať „navždy zadarmo“, len „zadarmo“. Až keď budeš vedieť, čo bude platené, sľúbiš, čo ostane.
3. **Texty na webe a v App Store Connect** môžem pripraviť hneď, ak povieš, komu ich dať.

## 7. Čo neviem

- Nevidím tvoj účet v App Store Connect, takže neviem, či už existujú produkty alebo skupina predplatného.
- Neviem, ktoré zo 44 textov má Antigravity v preklade na webe; web nečítam nad rámec vyhľadania slov.
