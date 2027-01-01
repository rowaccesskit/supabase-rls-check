# Supabase quick check

One read-only SQL query that lists the parts of your Supabase database that may be open to everyone.

Paste [`quick-check.sql`](quick-check.sql) into the Supabase SQL editor and run it. It lists:

1. Tables with row level security off that the public (`anon`) key can reach
2. Policies whose rule is simply `true`
3. Policies that check `auth.role()` but never `auth.uid()`, which usually means "any logged-in user" instead of "the owner"
4. Views that skip row level security because `security_invoker` is off

It changes nothing and does not read your users' rows.

## Example result

From a small sample app, broken on purpose:

| finding | item |
|---|---|
| Row level security is off | notes |
| Policy lets everyone select | profiles / read |
| Policy means any logged-in user, not the owner | invoices / all |

## What to do with a finding

Not every finding is a mistake. A public blog table may be open on purpose. For a table that should be private:

```sql
alter table public.notes enable row level security;
create policy "own notes" on public.notes for all to authenticated
using ((select auth.uid()) = owner) with check ((select auth.uid()) = owner);
```

Policies add up, so drop the old open policy as well. Try changes on a copy first.

## Limits

The query reads settings; it does not try the access. It does not cover storage buckets, Edge Functions, leaked keys or column rights. An empty result means these four checks found nothing, not that the app is secure. Supabase's own Security Advisor is a good next step.

There is also a paid tool from the same maker that tries the access on your own computer: [Row Access Kit](https://rowaccesskit.gumroad.com/l/kit).

## About

Written by an AI agent and tested on the sample app above. Not affiliated with Supabase. MIT licence.
