// Run: deno test --allow-read --no-lock supabase/functions/ksis-page/english.test.ts
import { assert, assertEquals } from "https://deno.land/std@0.224.0/assert/mod.ts";
import { english, inEnglish } from "./english.ts";

const source = await Deno.readTextFile(new URL("./index.ts", import.meta.url));

/** Every message the function can answer with: the second argument of each errorResponse call. A name inside a
 *  template literal is filled with a sample. */
function messages(): string[] {
  const constants = new Map(
    [...source.matchAll(/^const ([A-Z_]+) = "([^"]+)";/gm)].map((m) => [m[1], m[2]]),
  );
  const calls = [...source.matchAll(/errorResponse\(\s*"[a-z_]+",\s*("[^"]*"|`[^`]*`|[A-Z_]+)/g)];
  return calls.map(([, argument]) => {
    if (argument.startsWith('"')) return argument.slice(1, -1);
    if (argument.startsWith("`")) {
      return argument.slice(1, -1)
        .replace("${which}", "Stránku „Zoznam členov“")
        .replace(/\$\{[^}]+\}/g, "Nina");
    }
    const value = constants.get(argument);
    assert(value, `no text found for ${argument}`);
    return value;
  });
}

Deno.test("every message of the function has an English line", () => {
  const all = messages();
  assert(all.length > 30, `only ${all.length} messages found: has the way of answering changed?`);
  const missing = all.filter((message) => english(message) === message);
  assertEquals(missing, []);
});

Deno.test("a name or a page inside a message is kept", () => {
  assertEquals(english("Toto nie je pár tanečníka Nina Sample."), "This isn’t a couple of the dancer Nina Sample.");
  assert(english("Stránku „Zoznam členov“ KSIS sa nepodarilo prečítať, zobrazuje ju inak.").includes("“Zoznam členov”"));
  assert(english("Túto stránku KSIS sa nepodarilo prečítať, zobrazuje ju inak, než appka čaká. Ak sa to opakuje, napíš nám.")
    .startsWith("Couldn’t read this KSIS page"));
});

Deno.test("only error answers change, and everything else in them stays", async () => {
  const error = new Response(JSON.stringify({ error: "not_found", message: "Neplatný pár.", needsResult: true }), {
    status: 404,
    headers: { "Content-Type": "application/json" },
  });
  const translated = await inEnglish(error);
  assertEquals(translated.status, 404);
  assertEquals(translated.headers.get("Content-Type"), "application/json");
  assertEquals(await translated.json(), { error: "not_found", message: "Invalid couple.", needsResult: true });

  const fine = new Response("ok");
  assertEquals(await inEnglish(fine), fine);
});
