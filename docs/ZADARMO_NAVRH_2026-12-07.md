# Appka celá zadarmo: návrh a stav (7. až 8. 12. 2026)

## Stav k 8. 12. 2026

Kód je hotový a zacommitovaný, nič nie je pushnuté. Rozhodnuté: sľub je len „zadarmo“
(nie „navždy zadarmo“) a konzola vlastníka už plány nedáva.

| Commit | Čo urobil |
|---|---|
| `ea5ea6a` | `AppFeatures.paidPlans = false`: všetci majú Premium, appka sa nepýta StoreKitu ani tabuľky plánov; 6 testov v `FreeForEveryoneTests` |
| `0d2103c` | konzola vlastníka nedáva plány; ostáva hľadanie, karta podpory, blokovanie, mazanie a záznam |
| `f4f8bfa` | bez okna „Odomklo sa ti“, bez „Ukáž mi“ a bez karty členstva v Profile |
| `ac1eb3c` | texty, ktoré tanečník ešte vidí, nehovoria o pláne ani o predplatnom |
| `c9daafa` | žiadna obrazovka sa nepýta na plán a neotvára okno s cenami |
| `3873c58` | **kód platieb zmazaný**; vlastník a blokovanie sú v `Account/AccountStanding.swift` |
| `281c0c3`, `aca8f63` | texty zmazaných obrazoviek preč z prekladov, posledné zmienky o pláne |

Kód platieb, ako bol pred zmenou, je v gite v značke `payments-before-free-2026-12-07` (zatiaľ len na tomto Macu).

Zmluvné podmienky v appke sú upravené 10. 12.: §4 je „Cena“ („Encore je zadarmo. Aplikácia neobsahuje nákupy ani
predplatné.“), bod o VIP licenciách a veta o refundácii predplatného sú preč.

Ešte neurobené:
- **Web a App Store Connect:** miesta a navrhnuté znenie sú v `docs/ZADARMO_WEB_A_APP_STORE_2026-12-08.md`, postup krok za
  krokom pre App Store Connect (čo nechať, čo vyplniť, v akom poradí) v `docs/APP_STORE_CONNECT_PRECISTENIE_2026-12-09.md`.
  Podmienky na webe majú hovoriť to isté ako v appke.
- **Pred zapnutím trénerských nástrojov** treba zmeniť server: zápis lekcií tam stále žiada Premium a hosťujúci kľúč má
  limity podľa plánu (migrácia `20261009_coach_lessons_and_guest_keys.sql`). Zmenu databázy najprv ukážem ako SQL.
- Nič z toho nebolo skúšané na skutočnom iPhone.

Pôvodný návrh z 7. 12. ostáva nižšie, aby bolo vidieť, o čom sa rozhodovalo.

> Pôvodný stav (7. 12.): návrh, čaká na tvoje áno. Podľa CLAUDE.md (viac ako 2 súbory) najprv osnova, potom kód.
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

1. ✅ `AppFeatures.paidPlans = false` + jedna spoločná odpoveď + test (`ea5ea6a`).
2. ✅ Skryť vstupy: Profile karta, „Odomklo sa ti“, konzola vlastníka bez plánov (`0d2103c`, `f4f8bfa`). Okno s cenami
   ostalo v kóde a má 12 vstupov; každý je za kontrolou plánu, ktorá teraz vždy prejde (prečítané v kóde, na iPhone
   neskúšané).
3. ✅ Vyčistiť texty a katalóg (SK, EN) (`ac1eb3c`).
4. ✅ Dokumenty a CLAUDE.md.
5. ✅ Zoznam miest na webe a text pre Antigravity: `docs/ZADARMO_WEB_A_APP_STORE_2026-12-08.md`.

## 6. Čo potrebujem rozhodnúť od teba

1. **Spiace platby alebo zmazať kód platieb. ROZHODNUTÉ 8. 12.: zmazané a odložené v gite.** Tanečník nevidí rozdiel. Rozdiel je neskôr: spiace = zapnutie je
   prepínač a nová verzia, zmazané = platby sa píšu nanovo. Zmazať je väčší zásah (~30 súborov).
   **8. 12. sa opýtal:** môžu spiace platby ísť na review, alebo je lepšie kód odložiť a poslať appku zadarmo?
   **Odpoveď a môj tip (8. 12.): zmazať a odložiť do gitu, ešte pred prvým odoslaním na review.**
   - Review prejde v oboch prípadoch: nič sa v appke nedá otvoriť a nič sa nezapína zo servera.
   - Spiaci kód nič vopred neschváli. Keď platby vrátiš, ide to ako nová verzia s novými produktmi a Apple ich posudzuje
     odznova. Spiace platby teda nešetria kolo review, šetria len písanie kódu.
   - Pravidlo 2.3.1 hovorí o „hidden, dormant or undocumented features“. Presné znenie som 8. 12. nevedel znova overiť.
     Náš kód sa bez novej verzie zapnúť nedá, takže riziko je malé, ale nie nulové. Bez kódu platieb pochybnosť odpadne.
   - Spiaci kód sa kompiluje a testuje s každou zmenou a odporuje YAGNI z CLAUDE.md.
   - Cena: zásah do ~25 až 30 súborov a rozdelenie `SubscriptionManager` (vlastník a blokovanie ostanú). To je zmena
     štruktúry a presun súboru, ktorý podľa CLAUDE.md potrebuje tvoje výslovné áno. Odložiť = značka v gite na poslednom
     commite s platbami, späť sa to dá kedykoľvek (kód sa bude musieť zladiť s novou appkou).
2. **Čo sľúbiš do budúcnosti. ROZHODNUTÉ 8. 12.: len „zadarmo“, nikde „navždy zadarmo“.** Ak neskôr pribudne platená vec,
   tí, čo majú všetko zadarmo, by o niečo prišli. Až keď budeš vedieť, čo bude platené, sľúbiš, čo ostane.
3. **Texty na webe a v App Store Connect** môžem pripraviť hneď, ak povieš, komu ich dať.

## 7. Čo neviem

- Nevidím tvoj účet v App Store Connect, takže neviem, či už existujú produkty alebo skupina predplatného.
- Neviem, ktoré zo 44 textov má Antigravity v preklade na webe; web nečítam nad rámec vyhľadania slov.
