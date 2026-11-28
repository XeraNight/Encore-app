// One place for everything the landing page states about the app. Prices and plan contents mirror the
// iOS paywall (Encore/SubscriptionPaywallView.swift, EncoreProducts.storekit); change them together.

import type { Locale } from '@/components/LanguageProvider'

export const SITE_URL = 'https://www.encore-sk.com'
export const SUPPORT_EMAIL = 'support@encore-sk.com'
export const OPERATOR = 'Jakub Kalina'

/** Redirects to the App Store listing (set NEXT_PUBLIC_APP_STORE_ID on Vercel). */
export const APP_STORE_PATH = '/download/ios'

/**
 * Real screenshots from the app, in public/screens. While a screen is missing (undefined), the phone
 * frame shows a neutral branded placeholder instead.
 */
export const SCREENS: Record<'home' | 'canvas' | 'notes' | 'video' | 'plan' | 'competitions', string | undefined> = {
  home: '/screens/home.jpg',
  canvas: '/screens/canvas.jpg',
  notes: '/screens/home.jpg',
  video: undefined,
  plan: '/screens/plan.jpg',
  competitions: '/screens/competitions.jpg',
}

export type Billing = 'monthly' | 'annual'

export interface Plan {
  name: 'Free' | 'Plus' | 'Premium'
  tagline: string
  price: Record<Billing, string>
  /** Annual saving against twelve monthly payments, shown on the annual tab. */
  annualSaving?: string
  features: string[]
  highlighted?: boolean
}

export const PLANS: Plan[] = [
  {
    name: 'Free',
    tagline: 'Navždy zadarmo. Všetko podstatné na tréning.',
    price: { monthly: '0 €', annual: '0 €' },
    features: [
      'Parket a jedna zostava na každý tanec',
      'Poznámky, diktovanie a hlasové poznámky',
      'Tréningový plán a kalendár',
      'Výsledky a krížiky z KSIS',
      'Záloha vlastných zostáv v cloude',
      'Kópia zostavy pre partnera cez QR kód',
    ],
  },
  {
    name: 'Plus',
    tagline: 'Pre páry, ktoré trénujú každý týždeň.',
    price: { monthly: '5,99 €', annual: '49,99 €' },
    annualSaving: 'ušetríš 30 %',
    highlighted: true,
    features: [
      'Všetko z Free',
      'Neobmedzené zostavy na každý tanec',
      'Top 3 priority po lekcii: tri hlavné korekcie trénera na Domove',
      'Moja sezóna: krížiky podľa tancov, finále a vývoj počas sezóny',
      'Súťažný deň: tance v poradí a pri každom tvoje Top 3 pred kolom',
      'Vývoj tréningov: hodiny po týždňoch, mesiace sezóny a zvládnuté priority',
      'Strih hodinovej lekcie na jednotlivé figúry',
      'Vzhľad: ikony appky, motívy lístka v Encore aj v Apple Peňaženke a rámiky profilovky',
    ],
  },
  {
    name: 'Premium',
    tagline: 'Pre tých, ktorí chcú vidieť každý detail.',
    price: { monthly: '14,99 €', annual: '129,99 €' },
    annualSaving: 'ušetríš 28 %',
    features: [
      'Všetko z Plus',
      'Porovnanie so vzorom: priesvitný vzor, olovnica, sklon ramien',
      'Korekcie z porovnania uložené rovno k figúre',
      'Časová os figúry: prvý a posledný záber vedľa seba',
    ],
  },
]

export const PLANS_EN: Plan[] = [
  {
    name: 'Free',
    tagline: 'Free forever. Everything essential for practice.',
    price: { monthly: '€0', annual: '€0' },
    features: [
      '2D floor plan and one routine per dance',
      'Text notes, voice dictation, and audio notes',
      'Practice planner and training calendar',
      'Competition results and adjudicator marks from KSIS',
      'Cloud backup of your routines and notes',
      'Share a routine copy with your partner via QR code',
    ],
  },
  {
    name: 'Plus',
    tagline: 'For couples who train every week.',
    price: { monthly: '€5.99', annual: '€49.99' },
    annualSaving: 'save 30%',
    highlighted: true,
    features: [
      'Everything in Free',
      'Unlimited routines for every dance',
      'Top 3 post-lesson priorities: three key coach cues pinned on Home',
      'My Season: recall marks by dance, finals, and season progression',
      'Competition Day: dances in order with your Top 3 cues before each round',
      'Training trends: weekly hours, season months, and completed priorities',
      'Lesson Splitter: cut an hour-long lesson video into individual figures',
      'Appearance: app icons, Encore & Apple Wallet card themes, and profile frames',
    ],
  },
  {
    name: 'Premium',
    tagline: 'For dancers who want to see every detail.',
    price: { monthly: '€14.99', annual: '€129.99' },
    annualSaving: 'save 28%',
    features: [
      'Everything in Plus',
      'Reference comparison: ghost overlay, plumb line, shoulder tilt',
      'Comparison corrections saved straight to the figure',
      'Figure timeline: first and latest clips side by side',
    ],
  },
]

export const PLANS_BY_LOCALE: Record<Locale, Plan[]> = {
  sk: PLANS,
  en: PLANS_EN,
}

export const FAQ: { q: string; a: string }[] = [
  {
    q: 'Je Encore oficiálna aplikácia SZTŠ?',
    a: 'Nie. Encore je nezávislá aplikácia. Výsledky si ukladáš sám z verejného systému KSIS a jediným oficiálnym zdrojom výsledkov a bodov ostáva Slovenský zväz tanečného športu.',
  },
  {
    q: 'Ako sa do Encore dostanú moje výsledky?',
    a: 'V aplikácii otvoríš KSIS, nájdeš sa v zozname členov a ťukneš „Som to ja“. Encore spozná tvoje páry (aj skončené) a jedným ťuknutím uložíš výsledky súťaže aj s krížikmi od porotcov.',
  },
  {
    q: 'Funguje Encore bez internetu?',
    a: 'Áno. Zostavy, poznámky a plán máš priamo v telefóne, takže v sále bez signálu fungujú. Keď sa pripojíš na internet, tvoje vlastné dáta sa bezpečne zálohujú do cloudu.',
  },
  {
    q: 'Kto vidí moje zostavy a videá?',
    a: 'Tvoje zostavy a poznámky vidíš iba ty. Partnerovi môžeš poslať kópiu zostavy cez QR kód. Spojeniam sa po overení v KSIS zobrazia tvoje výsledky iba vtedy, ak si ich zdieľanie v Nastaveniach sám zapneš. Videá ostávajú v tvojich Fotkách.',
  },
  {
    q: 'Je Encore aj pre Android?',
    a: 'Zatiaľ je Encore iba pre iPhone. Verziu pre Android plánujeme neskôr.',
  },
  {
    q: 'Môžem Encore používať zadarmo?',
    a: 'Áno, navždy. Free obsahuje parket, poznámky, plán, výsledky z KSIS aj poslanie kópie zostavy partnerovi cez QR kód. Plus a Premium pridávajú neobmedzené zostavy, Top 3 priority a analýzu videa.',
  },
  {
    q: 'Ako zruším predplatné?',
    a: 'V Nastaveniach iPhonu ťukni na svoje meno, potom Predplatné a Encore. Predplatné platí do konca zaplateného obdobia a potom sa už neobnoví.',
  },
  {
    q: 'Ako zmažem svoj účet?',
    a: 'V aplikácii v Profile → Nastavenia → Zmazať účet a osobné dáta. Zmažú sa všetky tvoje údaje na serveri. Postup nájdeš aj na stránke Zmazanie účtu.',
  },
]

export const FAQ_EN: { q: string; a: string }[] = [
  {
    q: 'Is Encore an official SZTŠ app?',
    a: 'No. Encore is an independent app. You save your own results from the public KSIS portal, and the Slovak DanceSport Federation (SZTŠ) remains the sole official source of competition results and points.',
  },
  {
    q: 'How do my competition results get into Encore?',
    a: 'Open KSIS inside the app, find yourself in the member directory, and tap "That’s me". Encore recognizes your partnerships (including past ones) and saves competition results with adjudicator recall marks in one tap.',
  },
  {
    q: 'Does Encore work offline?',
    a: 'Yes. Your routines, notes, and planner live on your iPhone, so everything works in studios with no reception. Once you’re back online, your data backs up securely to the cloud.',
  },
  {
    q: 'Who can see my routines and videos?',
    a: 'Only you can see your routines and notes. You can share a copy of a routine with your partner via QR code. Connected dancers only see your verified KSIS results if you explicitly turn sharing on in Settings. Training videos stay in your Photos library.',
  },
  {
    q: 'Is Encore available on Android?',
    a: 'Encore is currently iPhone-only. An Android version is planned for a future release.',
  },
  {
    q: 'Can I use Encore for free?',
    a: 'Yes, forever. Free includes the 2D floor, notes, planner, KSIS results, and QR routine sharing with your partner. Plus and Premium add unlimited routines, Top 3 priorities, and video analysis tools.',
  },
  {
    q: 'How do I cancel my subscription?',
    a: 'Open iPhone Settings, tap your name, then Subscriptions and select Encore. Your plan remains active until the end of the current billing period and won’t renew afterward.',
  },
  {
    q: 'How do I delete my account?',
    a: 'In the app, go to Profile → Settings → Delete account and personal data. All of your data is permanently removed from our servers. You can also follow the instructions on our Delete Account page.',
  },
]

export const FAQ_BY_LOCALE: Record<Locale, { q: string; a: string }[]> = {
  sk: FAQ,
  en: FAQ_EN,
}
