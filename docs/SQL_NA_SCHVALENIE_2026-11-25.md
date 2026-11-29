# SQL na schválenie (25. 11. 2026): účet majiteľa sa z konzoly nemení

**Stav 29. 11. 2026: APLIKOVANÉ na produkciu** (jeho „dorob to sql pre majitelskú konzolu“), migrácia `20261129_owner_account_protected.sql`. Overené v transakcii vrátenej späť: pri účte majiteľa štyri funkcie hlásia `42501` a darovanie cez e-mail `OWNER_ACCOUNT`; pri cudzom účte fungujú, cudzí človek je odmietnutý; oprávnenia funkcií sa nezmenili.

## Prečo
Majiteľská konzola je nástroj na cudzie účty. Dnes server pri **vlastnom** účte majiteľa nehlídá všetko:

| Funkcia | Čo urobí s účtom majiteľa dnes |
|---|---|
| `admin_set_account_status` (blokovanie) | odmietne (`SELF`), už je v poriadku |
| `owner-delete-account` (zmazanie) | odmietne („Vlastný účet sa tu zmazať nedá“), už je v poriadku |
| `owner_grant_plan`, `admin_grant_entitlement_by_email` | zapíše riadok s plánom pre majiteľa (v appke nič nemení, ale konzola ho potom ukazuje ako Free alebo Zrušený) |
| `owner_unlink_dancer` | **zmaže KSIS prepojenie, všetky výsledky a páry majiteľa** |
| `owner_remove_couple` | **zmaže pár majiteľa a jeho výsledky** |
| `owner_remove_connection` | zruší spojenie majiteľa |

Po zmene server odmietne aj tieto štyri, keď cieľom je účet majiteľa (`is_owner_account(p_user)`). Aj ukradnutá relácia majiteľa tak nezmaže ani nezmení účet majiteľa z konzoly. Svoje dáta si majiteľ spravuje v appke ako každý (tam to riešia RLS politiky), konzola je len na cudzie účty.

Zmena v databáze je len pridaný riadok kontroly na začiatku štyroch funkcií a jeden vo funkcii podľa e-mailu. Všetko ostatné v nich ostáva presne tak, ako je dnes.

## SQL
```sql
-- The owner's own account is not changed from the console: not its plan, its KSIS link, its couples or its connections.
-- Banning (admin_set_account_status) and deleting (owner-delete-account) already refuse it.

create or replace function public.owner_grant_plan(p_user uuid, p_tier text, p_duration_months integer, p_note text)
 returns void
 language plpgsql
 security definer
 set search_path to ''
as $function$
declare
  v_tier text := lower(p_tier);
  v_expires timestamptz := case when p_duration_months > 0 then now() + make_interval(months => p_duration_months) end;
begin
  if not public.is_app_owner() then
    raise exception 'Only the owner grants' using errcode = '42501';
  end if;
  if public.is_owner_account(p_user) then
    raise exception 'The owner account has no plan to change' using errcode = '42501';
  end if;
  if v_tier not in ('free', 'plus', 'premium') then
    raise exception 'Unknown plan' using errcode = '22023';
  end if;
  insert into public.user_entitlements (user_id, tier, source, expires_at, granted_by, notes, updated_at)
  values (p_user, v_tier, 'owner_grant', v_expires, auth.uid(), p_note, now())
  on conflict (user_id) do update set
    tier = excluded.tier, source = excluded.source, expires_at = excluded.expires_at,
    granted_by = excluded.granted_by, notes = excluded.notes, updated_at = now();
  perform public.log_owner_action(p_user, 'grant_plan', initcap(v_tier) || case
    when v_tier = 'free' then ''
    when v_expires is null then ' navždy'
    else ' do ' || to_char(v_expires, 'FMDD. FMMM. YYYY') end);
end $function$;

create or replace function public.admin_grant_entitlement_by_email(p_email text, p_tier text, p_duration_months integer default null::integer, p_note text default 'VIP Darovanie od majiteľa'::text)
 returns jsonb
 language plpgsql
 security definer
 set search_path to ''
as $function$
declare
  v_target uuid;
begin
  if not public.is_app_owner() then
    return jsonb_build_object('success', false, 'error_code', 'FORBIDDEN', 'message', 'Nemáš oprávnenie majiteľa aplikácie.');
  end if;
  if lower(p_tier) not in ('free', 'plus', 'premium') then
    return jsonb_build_object('success', false, 'error_code', 'BAD_TIER', 'message', 'Neplatná úroveň predplatného.');
  end if;
  select id into v_target from auth.users where lower(email) = lower(trim(p_email)) limit 1;
  if v_target is null then
    return jsonb_build_object('success', false, 'error_code', 'USER_NOT_FOUND',
                              'message', 'Používateľ ' || p_email || ' sa ešte nezaregistroval v Encore.');
  end if;
  if public.is_owner_account(v_target) then
    return jsonb_build_object('success', false, 'error_code', 'OWNER_ACCOUNT',
                              'message', 'Účet majiteľa má všetko odomknuté, plán sa mu nemení.');
  end if;
  perform public.owner_grant_plan(v_target, p_tier, p_duration_months, p_note);
  return jsonb_build_object('success', true, 'message', 'Plán ' || upper(p_tier) || ' bol úspešne udelený pre ' || p_email || '!');
end $function$;

create or replace function public.owner_unlink_dancer(p_user uuid)
 returns void
 language plpgsql
 security definer
 set search_path to ''
as $function$
declare
  v_number integer;
begin
  if not public.is_app_owner() then
    raise exception 'Only the owner unlinks' using errcode = '42501';
  end if;
  if public.is_owner_account(p_user) then
    raise exception 'The owner account is not unlinked from the console' using errcode = '42501';
  end if;
  delete from public.ksis_dancers where user_id = p_user returning person_number into v_number;
  if v_number is null then
    raise exception 'No dancer to unlink' using errcode = 'P0002';
  end if;
  delete from public.competition_results where user_id = p_user;
  delete from public.user_couples where user_id = p_user;
  perform public.log_owner_action(p_user, 'unlink_dancer', 'KSIS č. ' || v_number);
end $function$;

create or replace function public.owner_remove_couple(p_user uuid, p_couple uuid)
 returns void
 language plpgsql
 security definer
 set search_path to ''
as $function$
declare
  v_couple public.user_couples%rowtype;
begin
  if not public.is_app_owner() then
    raise exception 'Only the owner removes' using errcode = '42501';
  end if;
  if public.is_owner_account(p_user) then
    raise exception 'The owner account is not changed from the console' using errcode = '42501';
  end if;
  delete from public.user_couples where id = p_couple and user_id = p_user returning * into v_couple;
  if v_couple.id is null then
    raise exception 'No such couple' using errcode = 'P0002';
  end if;
  if v_couple.couple_id is not null then
    delete from public.competition_results where user_id = p_user and couple_id = v_couple.couple_id;
  end if;
  perform public.log_owner_action(p_user, 'remove_couple', 'pár č. ' || lpad(v_couple.pair_number::text, 5, '0'));
end $function$;

create or replace function public.owner_remove_connection(p_user uuid, p_connection uuid)
 returns void
 language plpgsql
 security definer
 set search_path to ''
as $function$
declare
  v_type text;
begin
  if not public.is_app_owner() then
    raise exception 'Only the owner removes' using errcode = '42501';
  end if;
  if public.is_owner_account(p_user) then
    raise exception 'The owner account is not changed from the console' using errcode = '42501';
  end if;
  update public.connections set status = 'revoked', updated_at = now()
   where id = p_connection and p_user in (user_a_id, user_b_id) and status in ('pending', 'accepted')
  returning relationship_type into v_type;
  if v_type is null then
    raise exception 'No such connection' using errcode = 'P0002';
  end if;
  perform public.log_owner_action(p_user, 'remove_connection', v_type);
end $function$;
```

## Ako to over­ím po nasadení
1. Zmena funkcií prešla a ďalej fungujú pre cudzí účet (volanie ako prihlásený používateľ cez simulovaný JWT majiteľa, v transakcii, ktorá sa vráti späť).
2. Volanie s cieľom `účet majiteľa` skončí chybou `42501` (alebo `OWNER_ACCOUNT` pri e-maile).
3. Bezpečnostná kontrola Supabase (advisors) a že oprávnenia funkcií (`execute`) ostali rovnaké.
