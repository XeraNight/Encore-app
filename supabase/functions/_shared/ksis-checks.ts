/**
 * Soft checks on what a KSIS reader returned: a page that ends where it should, two numbers a page gives twice that must
 * agree, a table that is not shorter than the page says, a cell with text that was read as nothing.
 *
 * A check that fails never stops a save: KSIS may be right and the rule an exception, and refusing a page is the readers'
 * job (they throw `layout_changed`). The failure goes to the app as a code, and the app tells the dancer in its own words
 * that the page may not have been read whole. Every check holds on every page saved in fixtures/ksis/ (the test says so)
 * and fails on the same page cut short or with one number changed.
 */
import { type HistoryAccount, type KsisCouplePage, type KsisMarks, type KsisResults, type KsisSlpStandings, lostRows } from "./ksis-pages.ts";

export type KsisWarning =
  /** The page does not end with KSIS's footer: it was cut short, or it is an error page. */
  | "page_incomplete"
  /** A cell in the couple's history holds text that was read as nothing. */
  | "unread_cells"
  /** Competitions of the couple's history that were left out because their date, category or place could not be read. */
  | "history_rows_left_out"
  /** A results page lists fewer couples than its header says started. */
  | "rows_fewer_than_couples"
  /** A round of the judges' marks has another number of couples than the competition's advancement key. */
  | "rounds_differ_from_key"
  /** A Slovenský pohár total is not the sum of the couple's best rounds. */
  | "cup_total_differs";

/** The marks the footer of a KSIS page can be found by; the page of every kind that is a whole page carries one. */
const PAGE_END_MARKERS = ['class="footer"', "© KSIS", "&copy; KSIS"];

/** The page was read to its end. A search or a couple's detail is a part of a page and has no footer: do not ask it. */
export function hasPageEnd(html: string): boolean {
  return PAGE_END_MARKERS.some((marker) => html.includes(marker));
}

/** Warnings of a couple's page: what it holds that was not read, and what was left out on the way to the database. */
export function checkCouplePage(page: KsisCouplePage, account: HistoryAccount): KsisWarning[] {
  const warnings: KsisWarning[] = [];
  if (page.unreadCells > 0) warnings.push("unread_cells");
  if (lostRows(account) > 0) warnings.push("history_rows_left_out");
  return warnings;
}

/** A results page names the number of couples and lists them all: fewer rows than that is a table that was cut. */
export function checkResults(page: KsisResults): KsisWarning[] {
  const couples = page.competition.couples;
  return couples !== null && page.rows.length < couples ? ["rows_fewer_than_couples"] : [];
}

/**
 * "Postupový kľúč: 13 ->9 ->6" is the number of couples in each round, and each round's table lists them all. The last
 * round that is published is not judged while the key has more rounds: on the day of a competition it may be half done.
 */
export function checkMarks(page: KsisMarks): KsisWarning[] {
  const key = page.competition.advancement;
  if (key.length === 0) return [];
  const finished = page.rounds.length >= key.length;
  const differs = page.rounds.some((round, index) =>
    index < key.length && (finished || index < page.rounds.length - 1) && round.entries.length !== key[index]
  );
  return differs ? ["rounds_differ_from_key"] : [];
}

/** "Do výslednej sumy sú započítané len 4 najlepšie súťaže": the total is the sum of the best rounds of the couple. */
export function checkSlpStandings(page: KsisSlpStandings): KsisWarning[] {
  const counted = page.countedRounds;
  if (counted === null) return [];
  const differs = page.entries.some((entry) => {
    const best = entry.rounds.map((round) => round?.points ?? 0).sort((a, b) => b - a).slice(0, counted);
    return best.reduce((sum, points) => sum + points, 0) !== entry.total;
  });
  return differs ? ["cup_total_differs"] : [];
}

/**
 * The reply with `warnings` when there are any, and unchanged when there are none (a quiet reply stays as it was). A reply
 * that already warns keeps its warnings: a page cut short is told next to what its reader found wrong, not instead of it.
 */
export function withWarnings<Reply extends object>(reply: Reply, warnings: readonly KsisWarning[]): Reply & { warnings?: KsisWarning[] } {
  if (warnings.length === 0) return reply;
  return { ...reply, warnings: [...new Set([...((reply as { warnings?: KsisWarning[] }).warnings ?? []), ...warnings])] };
}
