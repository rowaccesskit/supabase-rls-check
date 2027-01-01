-- Row Access Quick Check (free). Paste into the Supabase SQL editor and run.
-- It only reads your settings. It changes nothing and does not read your users' rows.
with t as (
  select c.oid, c.relname, c.relrowsecurity as rls from pg_class c
  where c.relnamespace = 'public'::regnamespace and c.relkind in ('r','p') and not c.relispartition
)
select 1 as rank, 'Row level security is off' as finding, relname::text as item,
       'Anyone with your public key may be able to reach this table' as why from t
where not rls and (has_table_privilege('anon', oid, 'select') or has_table_privilege('anon', oid, 'insert')
  or has_table_privilege('anon', oid, 'update') or has_table_privilege('anon', oid, 'delete'))
union all
select 2, 'Policy lets everyone ' || lower(cmd), tablename || ' / ' || policyname, 'The rule is simply "true"'
from pg_policies where schemaname = 'public' and permissive = 'PERMISSIVE' and (qual = 'true' or with_check = 'true')
union all
select 3, 'Policy means any logged-in user, not the owner', tablename || ' / ' || policyname, coalesce(qual, with_check)
from pg_policies where schemaname = 'public' and permissive = 'PERMISSIVE'
  and coalesce(qual, '') || coalesce(with_check, '') ~ 'auth\.role\(\)' and coalesce(qual, '') || coalesce(with_check, '') !~ 'auth\.uid\(\)'
union all
select 4, 'View skips row level security', relname::text, 'security_invoker is not on'
from pg_class where relnamespace = 'public'::regnamespace and relkind = 'v'
  and not coalesce(reloptions::text ~* 'security_invoker=(true|on|1)', false) and has_table_privilege('anon', oid, 'select')
order by rank, item;
-- No rows back means these four checks found nothing. It does not prove that the app is secure.
-- To test the access itself, on your own computer: https://rowaccesskit.gumroad.com/l/kit (paid kit)
