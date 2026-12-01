// The app says which language it shows (x-encore-language). The function writes its messages in Slovak; for English
// they are turned here, at the one place every answer leaves. KSIS page and menu names stay as KSIS shows them.
// A message without a line here would stay Slovak; english.test.ts fails before that can ship.

const UNREADABLE = "KSIS sa nepodarilo prečítať, zobrazuje ju inak, než appka čaká. Ak sa to opakuje, napíš nám.";
const UNREADABLE_EN = "it looks different from what the app expects. If this keeps happening, write to us.";

const EXACT: Record<string, string> = {
  "Použi POST.": "Use POST.",
  "Vyžaduje sa prihlásenie.": "You need to be signed in.",
  "Stránka je príliš veľká.": "The page is too large.",
  "Neplatná požiadavka.": "Invalid request.",
  "Tvoj účet je zablokovaný.": "Your account is blocked.",
  "Čítaš príliš rýchlo. Počkaj chvíľu a skús to znova.": "You’re reading too fast. Wait a moment and try again.",
  "Neznáma akcia.": "Unknown action.",
  "Uloženie sa nepodarilo. Skús to znova.": "Saving failed. Try again.",
  "Máš uložených príliš veľa párov.": "You have too many couples saved.",
  "Chýba stránka.": "The page is missing.",
  "Neplatná adresa stránky.": "Invalid page address.",
  "Najprv sa nájdi v zozname členov: Členská základňa → Zoznam členov.":
    "First find yourself in the member list: Členská základňa → Zoznam členov.",
  "Potvrď, že partner(ka) súhlasí so zobrazením spoločných výsledkov.":
    "Confirm that your partner agrees to showing your shared results.",
  "Tohto tanečníka na stránke nevidím. Vyhľadaj ho znova.": "That dancer isn’t on the page. Search for them again.",
  "Na tejto stránke nie je tvoj pár. Vyhľadaj svoje priezvisko a odškrtni Aktívne.":
    "Your couple isn’t on this page. Search for your surname and untick Aktívne.",
  "Toto nie je stránka tvojho prepojeného páru.": "This isn’t the page of your linked couple.",
  "Máš uložených príliš veľa súťaží.": "You have too many competitions saved.",
  "Tvoj prepojený pár v tejto súťaži nie je.": "Your linked couple isn’t in this competition.",
  "Pri tejto súťaži chýba disciplína alebo dátum, nedá sa uložiť.":
    "This competition has no discipline or date, so it can’t be saved.",
  "Táto súťaž má dátum, ktorý ešte nenastal alebo je príliš starý.":
    "This competition’s date is in the future or too old.",
  "KSIS zatiaľ nezverejnil hodnotenie porotcov k tejto súťaži.":
    "KSIS hasn’t published the judges’ marks for this competition yet.",
  "Tvoj prepojený pár v tomto hodnotení nie je.": "Your linked couple isn’t in these marks.",
  "Pri tomto hodnotení chýba číslo súťaže.": "These marks have no competition number.",
  "Hodnotenie je príliš veľké na uloženie.": "These marks are too large to save.",
  "Najprv ulož výsledok tejto súťaže: otvor Výsledkovú listinu alebo stránku svojho páru.":
    "First save this competition’s result: open its Výsledková listina or your couple’s page.",
  "Neplatný pár.": "Invalid couple.",
  "Neplatný výsledok.": "Invalid result.",
  [`Túto stránku ${UNREADABLE}`]: `Couldn’t read this KSIS page: ${UNREADABLE_EN}`,
};

/** Messages with a name in them. */
const PATTERNS: [RegExp, (name: string) => string][] = [
  [/^Toto nie je pár tanečníka (.+)\.$/, (name) => `This isn’t a couple of the dancer ${name}.`],
  [/^Stránku „(.+)“ KSIS sa nepodarilo prečítať,/, (page) => `Couldn’t read the KSIS page “${page}”: ${UNREADABLE_EN}`],
];

/** The English for a message of this function, or the message itself when there is none. */
export function english(message: string): string {
  if (message in EXACT) return EXACT[message];
  for (const [pattern, say] of PATTERNS) {
    const found = message.match(pattern);
    if (found) return say(found[1]);
  }
  return message;
}

/** An error answer with its message in English; every other answer as it is. */
export async function inEnglish(response: Response): Promise<Response> {
  if (response.ok) return response;
  const body = await response.clone().json().catch(() => null);
  if (typeof body?.message !== "string") return response;
  return new Response(JSON.stringify({ ...body, message: english(body.message) }), {
    status: response.status,
    headers: response.headers,
  });
}
