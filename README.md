# 💃 ENCORE — Tanečný Asistent & Choreografický Systém
### *Oficiálna dokumentácia a architektonický rozcestník*

Encore je prémiová natívna iOS aplikácia (SwiftUI + SwiftData + Supabase) navrhnutá pre súťažných tanečníkov (Standard & Latin), trénerov a tanečné kluby. 

Hlavným poslaním Encore je **zrýchliť progres tanečníka a odstrániť stratu času** — umožniť po lekcii za 5 sekúnd zapísať alebo nadiktovať poznámky k figúre, priradiť video a nestratiť priestorovú orientáciu na tanečnom parkete.

---

## 🧭 Prehľad Dokumentácie (Rozcestník pre Vývoj & Claude)

Pre maximálny prehľad je projekt rozdelený do špecializovaných dokumentov:

| Dokument | Účel & Obsah |
| :--- | :--- |
| **[`app.md`](./app.md)** | **Kompletný stav kódu a architektúra:** Čo všetko je v appke hotové, ako funguje jadro (Core Loop), prehľad obrazoviek, opravené chyby (mikrofón, hit-testing). |
| **[`LEGAL_AND_COMPLIANCE_CHECKLIST.md`](./LEGAL_AND_COMPLIANCE_CHECKLIST.md)** | **App Store Release & Právna ochrana:** Apple Developer účet, TestFlight, StoreKit 2 platby, GDPR, riziká obrázkov z Pinterestu a ich legálna náhrada. |
| **[`BRAND_GUIDELINES.md`](./BRAND_GUIDELINES.md)** | **Brand & Dizajnový systém:** Farby (Obsidian, Gold, Velvet Crimson), typografia, UI komponenty, filozofia "Jedna hlavná vec" a UI/UX pravidlá. |
| **[`SECURITY.md`](./SECURITY.md)** | **Bezpečnosť & Supabase:** RLS pravidlá, Apple Wallet certifikáty a ochrana dát. |
| **[`MOZNE_CHYBY.md`](./MOZNE_CHYBY.md)** | **Register 90 zraniteľných scenárov:** Riešenie pádov, plného disku, offline režimu, konfliktov audia a stresových situácií na súťaži. |
| **[`docs/DEVOPS_AND_ANALYTICS_PLAYBOOK.md`](./docs/DEVOPS_AND_ANALYTICS_PLAYBOOK.md)** | **PostHog Analytika & Monitoring:** Sledovanie používateľov, konverzie predplatného, pádové logy a škálovanie na 1000+ používateľov. |

---

## 🛠️ Technický Stack
- **iOS:** Swift 5.10 / Swift 6, SwiftUI, SwiftData, AVFoundation, Speech, PassKit.
- **Backend:** Supabase (PostgreSQL, Row Level Security, Auth, Storage, Edge Functions v Deno).
- **Web:** Next.js 15, TypeScript, Tailwind CSS, Vercel.
- **Analytika:** PostHog EU, Xcode Organizer.
