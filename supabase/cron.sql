-- Geplande taken (Supabase Cron). Vooraf: Database → Extensions → zet "pg_cron" en "pg_net" aan.
-- Vervang PROJECT_URL (bv. https://abcd1234.supabase.co).
-- De code waarmee de taken de functies oproepen staat NIET in dit bestand en niet in de taak zelf, maar in Supabase Vault
-- onder de naam "cron_secret". Ze moet gelijk zijn aan het geheim CRON_SECRET bij Edge Functions → Secrets.
--   Eerste keer:   select vault.create_secret('<zelfde waarde als CRON_SECRET>', 'cron_secret');
--   Vervangen:     zet de nieuwe waarde klaar als "cron_secret_next" (de taken proberen dan beide),
--                  pas CRON_SECRET aan bij Edge Functions, en verwijder daarna de oude "cron_secret" en hernoem de nieuwe.

-- Meldingen elke minuut laten controleren.
select cron.schedule(
  'thuisbasis-meldingen',
  '* * * * *',
  $$ select net.http_post(
       url := 'PROJECT_URL/functions/v1/notify',
       headers := jsonb_build_object('Content-Type', 'application/json', 'x-cron-secret', s.decrypted_secret),
       body := '{}'::jsonb
     ) from vault.decrypted_secrets s where s.name in ('cron_secret', 'cron_secret_next'); $$
);

-- Google Agenda → Thuisbasis, elke 15 minuten (functie gcal; geheimen GCAL_RUBEN en GCAL_CHARLOTTE = geheime iCal-adressen).
select cron.schedule(
  'thuisbasis-agenda-sync',
  '*/15 * * * *',
  $$ select net.http_post(
       url := 'PROJECT_URL/functions/v1/gcal',
       headers := jsonb_build_object('Content-Type', 'application/json', 'x-cron-secret', s.decrypted_secret),
       body := '{}'::jsonb, timeout_milliseconds := 60000
     ) from vault.decrypted_secrets s where s.name in ('cron_secret', 'cron_secret_next'); $$
);

-- Wekelijkse reservekopie van alle gezinsgegevens (zie backup.sql), zondag 03:17 UTC.
select cron.schedule('thuisbasis-reservekopie', '17 3 * * 0', 'select public.docs_snapshot()');
