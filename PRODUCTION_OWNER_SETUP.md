# Café Quantum production owner bootstrap

Project reference: `fgidcuxhyxcnvpsitkpn`. Migrations `001`–`005` are already applied. Do not reset, replay, or re-run them.

## 1. Create the owner through Supabase Dashboard

In **Authentication → Users**, use **Add user** for the real owner’s existing email only if that user is not already present. Prefer an invitation or password reset flow managed by the owner; do not create or share a default password. Copy that user’s UUID from the Users table.

Before inserting any profile, run this read-only preflight in **SQL Editor**, replacing `OWNER_AUTH_UUID`:

```sql
select u.id, u.email, u.email_confirmed_at, p.store_id, p.role, p.is_active
from auth.users u
left join public.profiles p on p.id = u.id
where u.id = 'OWNER_AUTH_UUID'::uuid;
```

Continue only if this returns exactly the intended owner and `store_id` is null. This prevents reassigning an existing staff account.

## 2. Create the store and owner profile

Run this one transaction in the production SQL Editor after reviewing the UUID. It uses only columns that exist in migrations `001`–`005`; it does not create sales, orders, inventory, address, phone, tax, or payment data.

```sql
begin;

insert into public.stores (name, slug)
values ('Café Quantum', 'cafe-quantum')
returning id, name, slug;

insert into public.profiles (id, store_id, role, is_active)
select
  'OWNER_AUTH_UUID'::uuid,
  s.id,
  'owner'::public.staff_role,
  true
from public.stores s
where s.slug = 'cafe-quantum';

commit;
```

If either statement fails, use `rollback;` rather than attempting a modified retry. Verify afterward:

```sql
select s.id, s.name, s.slug, p.id as owner_user_id, p.role, p.is_active
from public.stores s
join public.profiles p on p.store_id = s.id
where s.slug = 'cafe-quantum';
```

`public.stores` has `address`, `phone`, `receipt_footer`, and `tax_rate` after migration `003`. Leave address, phone, and tax unchanged until Café Quantum supplies them. No currency or timezone column exists in the deployed schema, so do **not** issue guessed SQL for INR or `Asia/Kolkata`. The application displays Indian rupees, but persistent currency/timezone configuration requires a separately reviewed additive migration.

## 3. Invite staff securely

After the owner can sign in, use the deployed `invite-staff` Edge Function. It validates the caller JWT, active profile, and role before using the server-managed service role to invite `manager`, `cashier`, or `kitchen` staff. Never put a service-role key in Render or the SPA.

Before inviting, check **Edge Functions → invite-staff → Secrets** in the dashboard. Supabase-managed function credentials must be available there; they are not frontend variables. The owner should call the function from the authenticated staff workflow once that UI is wired, or invoke it from the Dashboard’s authenticated function testing interface with the owner session. Confirm the new staff profile has the intended role and `is_active = true` before staff use the POS.

## 4. Render static site

Use the included `render.yaml` or configure a Static Site manually:

```text
Build command: npm ci && npm run build
Publish directory: dist
VITE_SUPABASE_URL=https://fgidcuxhyxcnvpsitkpn.supabase.co
VITE_SUPABASE_ANON_KEY=<project publishable/anon key>
```

Do not add `SUPABASE_SERVICE_ROLE_KEY`, a database password, a Supabase access token, or test credentials to Render frontend variables.

## Launch blockers

Before accepting real payments, perform authenticated but non-financial checks: owner login, store dashboard read, product read, staff invitation, cashier restriction, and public menu read. Then test checkout, payment, cash-session closing, online-order acceptance, and RLS isolation in a controlled staging environment. This production project must not receive fabricated completed sales merely to prove tests.
