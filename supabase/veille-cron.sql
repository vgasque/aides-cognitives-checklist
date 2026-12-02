-- supabase/veille-cron.sql — PLANIFIER LA VEILLE APP FERMÉE (v5.190, A897)
--
-- FACULTATIF, et à jouer UNE FOIS, à la main, dans l'éditeur SQL — APRÈS `schema.sql` et le déploiement de la fonction
-- `ia`. Sans ce fichier tout le reste marche : l'app cherche à l'ouverture, comme avant, et son réglage « App fermée »
-- dit que la tâche n'est pas installée sur ce serveur.
--
-- CE QU'IL FAIT : toutes les dix minutes, la base appelle la fonction `ia` avec un secret. La fonction sert alors les
-- comptes dont le rendez-vous hebdomadaire est passé (recherches sur PubMed ; lecture par l'IA du compte s'il l'a
-- choisi), un peu à chaque passage.
--
-- AVANT DE JOUER CE FICHIER :
--   1. Tableau de bord › Database › Extensions : activer `pg_cron` et `pg_net`.
--   2. Choisir un secret (32 caractères au moins), par exemple :   openssl rand -hex 32
--      et le poser sur la fonction :   supabase secrets set VEILLE_SECRET=<le secret> --project-ref <ref>
--   3. Remplacer ci-dessous les TROIS valeurs entre chevrons : la référence du projet, sa clé publique (« publishable »
--      ou « anon » — elle est déjà dans l'app, ce n'est pas un secret), et le secret de l'étape 2.
--
-- LE SECRET EST RANGÉ DANS LE COFFRE DE LA BASE (Vault), pas dans le texte de la tâche : la table des tâches planifiées
-- est lisible par plus de rôles que le coffre.
--
-- POUR ARRÊTER :   select cron.unschedule('veille-app-fermee');
-- POUR VOIR SI ELLE TOURNE :   select * from cron.job_run_details order by start_time desc limit 5;
--                              select at from public.veille_tick;      -- l'heure du dernier passage servi par la fonction

select vault.create_secret('https://<REF_DU_PROJET>.supabase.co/functions/v1/ia', 'veille_url');
select vault.create_secret('<CLE_PUBLIQUE>', 'veille_cle_publique');
select vault.create_secret('<SECRET_DE_L_ETAPE_2>', 'veille_secret');

select cron.schedule('veille-app-fermee', '*/10 * * * *', $cron$
  select net.http_post(
    url := (select decrypted_secret from vault.decrypted_secrets where name = 'veille_url'),
    headers := jsonb_build_object(
      'Content-Type', 'application/json',
      'Authorization', 'Bearer ' || (select decrypted_secret from vault.decrypted_secrets where name = 'veille_cle_publique'),
      'apikey', (select decrypted_secret from vault.decrypted_secrets where name = 'veille_cle_publique'),
      'x-veille-secret', (select decrypted_secret from vault.decrypted_secrets where name = 'veille_secret')),
    body := '{}'::jsonb,
    timeout_milliseconds := 8000);
$cron$);
