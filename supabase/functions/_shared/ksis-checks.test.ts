// Run: deno test --allow-read --allow-env supabase/functions/_shared/ksis-checks.test.ts
// Every check is tried twice: on the real pages saved in fixtures/ksis/ (it must stay silent) and on the same page spoiled
// the way KSIS or the network could spoil it (it must speak). A check that only passes the first would warn at nothing.
import { assert, assertEquals } from "https://deno.land/std@0.224.0/assert/mod.ts";
import {
  checkCouplePage,
  checkMarks,
  checkResults,
  checkSlpStandings,
  hasPageEnd,
  withWarnings,
} from "./ksis-checks.ts";
import { accountHistory, historyToStore, lostRows, parseCouplePage, parseMarks, parseResults, parseSlpStandings } from "./ksis-pages.ts";

const fixture = (name: string): string =>
  Deno.readTextFileSync(decodeURIComponent(new URL(`../../../fixtures/ksis/${name}`, import.meta.url).pathname));

/** The pages of KSIS that are whole pages (not the search and the couple's detail, which are parts of one). */
const WHOLE_PAGES = [
  "calendar.html",
  "couple_page_18967.html",
  "couple_page_18978.html",
  "couples_list_95397.html",
  "couples_list_ended.html",
  "marks_10t_11517.html",
  "marks_12094.html",
  "marks_ajs_12248.html",
  "marks_wdsf_11197.html",
  "members_list.html",
  "registrations_2271.html",
  "results_10t_11517.html",
  "results_12094.html",
  "results_slp_12250.html",
  "results_wdsf_12131.html",
  "slp_standings_dospeli_stt.html",
];
const RESULTS = ["results_12094.html", "results_10t_11517.html", "results_slp_12250.html", "results_wdsf_12131.html"];
const MARKS = ["marks_12094.html", "marks_10t_11517.html", "marks_ajs_12248.html", "marks_wdsf_11197.html"];
const COUPLES = ["couple_page_18967.html", "couple_page_18978.html"];

Deno.test("the footer is on every whole page and gone from the same page cut in half", () => {
  for (const name of WHOLE_PAGES) {
    const html = fixture(name);
    assert(hasPageEnd(html), `${name} has no footer`);
    assert(!hasPageEnd(html.slice(0, Math.floor(html.length / 2))), `${name} cut in half still has one`);
  }
});

Deno.test("an error page of a server is no page that ends", () => {
  assert(!hasPageEnd("<html><head><title>502 Bad Gateway</title></head><body><h1>Bad Gateway</h1></body></html>"));
  assert(!hasPageEnd(""));
});

Deno.test("a search and a couple's detail are parts of a page: they have no footer and are not asked for one", () => {
  assert(!hasPageEnd(fixture("search_tanecny.html")));
  assert(!hasPageEnd(fixture("couple_detail_95397.html")));
});

Deno.test("couple page: real pages read whole, nothing left out for a reason, no unread cell", () => {
  for (const name of COUPLES) {
    const page = parseCouplePage(fixture(name));
    const account = accountHistory(page.history);
    assertEquals(page.unreadCells, 0, name);
    assertEquals(lostRows(account), 0, name);
    assertEquals(checkCouplePage(page, account), [], name);
    // The kept rows are the ones historyToStore always kept.
    assertEquals(account.stored, historyToStore(page.history), name);
  }
});

Deno.test("couple page: the rows a WDSF competition held in Slovakia lists twice are copies, not a loss", () => {
  const account = accountHistory(parseCouplePage(fixture("couple_page_18967.html")).history);
  assertEquals(account.ignored, { badDate: 0, unknownCategory: 0, noPlace: 0, copy: 4 });
});

Deno.test("couple page: a points cell KSIS writes another way is counted as unread, not read as no points", () => {
  // The cell, not the same points in the header over the table.
  const html = fixture("couple_page_18967.html").replace(">44/2F</td>", ">44 / 2 finále</td>");
  const page = parseCouplePage(html);
  assertEquals(page.unreadCells, 1);
  assertEquals(checkCouplePage(page, accountHistory(page.history)), ["unread_cells"]);
});

Deno.test("couple page: a date, a place and a number of couples that cannot be read are counted too", () => {
  const html = fixture("couple_page_18978.html")
    .replace("<td>12.09.2026</td>", "<td>12. september</td>")
    .replace("<td>13</td>", "<td>trinásť</td>")
    .replace("<td>3.</td>", "<td>tretie</td>");
  const page = parseCouplePage(html);
  assertEquals(page.unreadCells, 3);
  // A row without a date is no competition we can keep either.
  assertEquals(checkCouplePage(page, accountHistory(page.history)), ["unread_cells", "history_rows_left_out"]);
});

Deno.test("couple page: a memorial of one dance is kept under its name, nothing is left out", () => {
  const name = "Memoriál Tauke Turebekova - SA";
  const page = parseCouplePage(fixture("couple_page_18978.html").replace("Dospelí D LAT", name));
  const account = accountHistory(page.history);
  assertEquals(account.stored.find((row) => row.entry.category === name)?.discipline, "OTHER");
  assertEquals(lostRows(account), 0);
  assertEquals(checkCouplePage(page, account), []);
});

Deno.test("results: every real page lists as many couples as it says started", () => {
  for (const name of RESULTS) assertEquals(checkResults(parseResults(fixture(name))), [], name);
});

Deno.test("results: a table with its last row cut off is told", () => {
  for (const name of RESULTS) {
    const cut = fixture(name).replace(/<tr[^>]*>(?:(?!<tr)[\s\S])*?<\/tr>\s*<\/tbody>/, "</tbody>");
    const page = parseResults(cut);
    assertEquals(page.rows.length, parseResults(fixture(name)).rows.length - 1, name);
    assertEquals(checkResults(page), ["rows_fewer_than_couples"], name);
  }
});

Deno.test("marks: every real page lists each round with the number of couples of the advancement key", () => {
  for (const name of MARKS) assertEquals(checkMarks(parseMarks(fixture(name))), [], name);
});

Deno.test("marks: a round with a couple missing is told", () => {
  const page = parseMarks(fixture("marks_12094.html"));
  page.rounds[0].entries.pop();
  assertEquals(checkMarks(page), ["rounds_differ_from_key"]);
  // Also the last round when the key has no more.
  const last = parseMarks(fixture("marks_12094.html"));
  last.rounds.at(-1)!.entries.pop();
  assertEquals(checkMarks(last), ["rounds_differ_from_key"]);
});

Deno.test("marks: on the day of a competition the round being danced is not judged", () => {
  const live = parseMarks(fixture("marks_12094.html"));
  live.rounds = live.rounds.slice(0, 1);
  assertEquals(checkMarks(live), []);
  live.rounds[0].entries.pop();
  assertEquals(checkMarks(live), [], "the last round published may still be filling");
  // But a finished round (one more is published after it) is judged.
  const second = parseMarks(fixture("marks_12094.html"));
  second.rounds = second.rounds.slice(0, 2);
  second.rounds[0].entries.pop();
  assertEquals(checkMarks(second), ["rounds_differ_from_key"]);
});

Deno.test("Slovenský pohár: the total of every couple is the sum of its best rounds", () => {
  const page = parseSlpStandings(fixture("slp_standings_dospeli_stt.html"));
  assertEquals(page.countedRounds, 4);
  assertEquals(checkSlpStandings(page), []);
});

Deno.test("Slovenský pohár: a total or a round that no longer fits is told", () => {
  const total = parseSlpStandings(fixture("slp_standings_dospeli_stt.html"));
  total.entries[3].total += 1;
  assertEquals(checkSlpStandings(total), ["cup_total_differs"]);

  const html = fixture("slp_standings_dospeli_stt.html").replace("1 (29)", "1 (28)");
  assertEquals(checkSlpStandings(parseSlpStandings(html)), ["cup_total_differs"]);
});

Deno.test("Slovenský pohár: without the number of counted rounds on the page there is nothing to compare", () => {
  const page = parseSlpStandings(fixture("slp_standings_dospeli_stt.html"));
  page.countedRounds = null;
  page.entries[0].total += 7;
  assertEquals(checkSlpStandings(page), []);
});

Deno.test("withWarnings: a quiet reply is left as it is and a warning is said once", () => {
  const reply = { kind: "results" };
  assert(withWarnings(reply, []) === reply);
  assertEquals(withWarnings(reply, ["page_incomplete", "unread_cells", "page_incomplete"]), {
    kind: "results",
    warnings: ["page_incomplete", "unread_cells"],
  });
});

Deno.test("withWarnings: a page cut short is told next to what the reader found wrong, not instead of it", () => {
  const reply = { kind: "results", warnings: ["rows_fewer_than_couples"] };
  assertEquals(withWarnings(reply, ["page_incomplete"]), { kind: "results", warnings: ["rows_fewer_than_couples", "page_incomplete"] });
  // The same warning twice is one, and nothing new leaves the reply as it came.
  assertEquals(withWarnings(reply, ["rows_fewer_than_couples"]), reply);
  assert(withWarnings(reply, []) === reply);
});
