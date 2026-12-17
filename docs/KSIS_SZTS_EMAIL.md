# E-mail pre SZTŠ: súhlas s používaním verejných údajov KSIS (návrh 28. 10., aktualizovaný 14. 12. 2026)

**Poradie:** 1. správa trénerovi, 2. e-mail zväzu, 3. ich odpoveď si odložíš, 4. až potom App Store Connect.
Kým písomný súhlas nemáš, Apple nepíš, že ho máš.

**Komu:** `szts@szts.sk`, všeobecný kontakt SZTŠ z výročnej správy 2024. Pred odoslaním ho over na szts.sk.
Kto spravuje KSIS, som verejne nenašiel, preto e-mail prosí o preposlanie (a trénera sa môžeš opýtať).

**Prečo:** pravidlo App Review 5.2.2 chce na obsah tretej strany povolenie a v App Store Connect (Content Rights)
to potvrdzuješ. Stačí krátka písomná odpoveď.

**Doplň:** meno trénera, telefón (ak chceš).

---

## 1. Správa trénerovi

Ahoj [meno], chcem ti dať vedieť, že appka Encore, na ktorej robím, pôjde do App Store. Je zadarmo. Pri súťažiach
si v nej tanečník otvorí svoje stránky v KSIS a uloží si z nich svoje výsledky. Kvôli tomu chcem poslať zväzu
(SZTŠ) e-mail, či s tým súhlasia, lebo Apple to pri kontrole aplikácie vyžaduje. Nevieš, kto u nich KSIS spravuje
a komu to mám poslať? A keď bude appka hotová, rád by som, keby si ju skúsil aj na svojom iPhone Duo.

---

## 2. E-mail zväzu

**Predmet:** Encore: súhlas s používaním verejných výsledkov z KSIS

Dobrý deň,

volám sa Jakub Kalina, tancujem za TK Ellegance Košice (Dospelí D) a popri škole robím aplikáciu Encore
pre iPhone. Je to tréningový denník pre tanečníkov a páry (zostavy na parkete, poznámky z lekcií, plán
tréningov). Bude v App Store zadarmo a bez reklám.

V aplikácii si tanečník môže otvoriť verejné stránky KSIS a uložiť si z nich svoje súťažné údaje. Chcem vás
poprosiť o súhlas s takýmto používaním a povedať vám presne, ako funguje:

- Stránky KSIS si otvára sám používateľ v okne priamo v aplikácii. Keď ťukne na Aktualizovať, aplikácia
  v tom istom okne otvorí jeho stránky (jeho páry a výsledky jeho súťaží) a prečíta z nich jeho údaje.
  Na pozadí nič nečíta a nič hromadne nesťahuje. Náš server na KSIS nechodí.
- Uložia sa len údaje o ňom: osobné číslo, meno, klub a triedy, jeho páry a pri jeho súťažiach trieda, body,
  finále, umiestnenia a krížiky porotcov. Výsledky a mená ostatných párov sa neukladajú.
- Údaje nezverejňujeme, nepredávame ani neposielame ďalej. Servery máme v EÚ.
- Aplikácia nie je oficiálna aplikácia SZTŠ a v popise v App Store to aj píše. Jediným oficiálnym zdrojom
  výsledkov ostáva SZTŠ. Názov ani logo zväzu nepoužívame.

Stačí mi krátka odpoveď, či s tým súhlasíte. Ak máte podmienky, napríklad ako má byť uvedený zdroj, rád sa im
prispôsobím. Aplikáciu vám tiež rád ukážem.

Ak KSIS spravuje niekto iný, budem vďačný za preposlanie.

Ďakujem,
Jakub Kalina
jakubkalina05@gmail.com
[telefón]

---

## Poznámky (do e-mailu nepatria)

- **Neposielaj** číslo preukazu ani heslá.
- **Ak odpovedia áno:** odpoveď si odlož (PDF alebo snímka). V App Store Connect potom pri Content Rights
  potvrdíš, že práva máš, do poznámok pre review pridáš jednu vetu, že SZTŠ súhlas potvrdil e-mailom
  (s dátumom), a odpoveď priložíš ako prílohu v App Review Information.
- **Kým neodpovedia:** Apple nepíš, že súhlas máš. Vydanie je aj tak najskôr budúci rok, čas je.
- **Ak odpovedia nie alebo s podmienkami:** povedz mi, čo napísali. Súťaže z KSIS vieme skryť, kým sa
  nedohodneme.
- **Neskôr, po ich súhlase:** druhý e-mail o automatike (serverové sledovanie, postup z kola v deň súťaže).
  KSIS chráni Cloudflare a náš server nepustí, preto vtedy poprosíme o pravidlo v Cloudflare s kľúčom od nich
  alebo o export. Najviac jedna požiadavka za sekundu, každá stránka raz pre všetkých, podpísané menom appky.
  Kľúč by išiel do Supabase → Edge Functions → Secrets ako `KSIS_ACCESS_KEY`, nikdy nie do kódu.
- **Voliteľne do druhého e-mailu:** pri skúšaní 9. 10. sme pri súťaži 12094 (Košice GP 2026, Dospelí D ŠTT)
  videli v záložke Skating inak 4. a 5. miesto než vo výsledkovej listine a chýbal porotca D. Pred spomenutím
  over, či to ešte platí.
- **Zdroje kontaktu:**
  - [Výročná správa SZTŠ 2024](https://szts.sk/wp-content/uploads/2025/06/2024_SZTS_vyrocna-sprava-oprava-final.pdf)
  - [Stanovy SZTŠ 2024](https://szts.sk/wp-content/uploads/2024/06/Stanovy-SZTS-2024.pdf)
