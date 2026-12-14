// One place for everything the landing page states about the app. The app is free: no plans, prices or
// subscriptions (decided 7. 12. 2026). Say only "zadarmo" / "free", never "forever".

import type { Locale } from '@/components/LanguageProvider'

export const SITE_URL = 'https://www.encore-sk.com'
export const SUPPORT_EMAIL = 'support@encore-sk.com'
export const OPERATOR = 'Jakub Kalina'

/** Encore in the App Store (its public Apple ID from App Store Connect). */
export const APP_STORE_URL = 'https://apps.apple.com/app/id6822448998'

/** Our own short link to APP_STORE_URL, used by buttons and printed QR codes. */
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
    a: 'Áno. Encore je zadarmo a všetko v appke je otvorené: zostavy, poznámky, kalendár, výsledky z KSIS aj nástroje na video.',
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
    a: 'Yes. Encore is free and everything in the app is open: routines, notes, calendar, KSIS results and the video tools.',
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
