# Disposable integration database

These tests never use production. Create a new Supabase project in the dashboard, note its project reference, and in the project dashboard create an owner and cashier through the normal Auth UI/admin workflow. Insert their `profiles` rows and a menu item through the SQL editor after applying migrations `001` through `005`.

Only for the local test process, set these environment variables in your shell or secret manager (never in the frontend `.env`): `SUPABASE_TEST_URL`, `SUPABASE_TEST_ANON_KEY`, `SUPABASE_TEST_OWNER_EMAIL`, `SUPABASE_TEST_OWNER_PASSWORD`, `SUPABASE_TEST_CASHIER_EMAIL`, `SUPABASE_TEST_CASHIER_PASSWORD`, and `SUPABASE_TEST_MENU_ITEM_ID`.

Validate the intended disposable target before applying migrations with `supabase link --project-ref <TEST_PROJECT_REF>` followed by `supabase projects list` and `supabase db push --dry-run`. Then use `supabase db push`. Deploy the function with `supabase functions deploy invite-staff`; set its service-role secret only in Supabase Dashboard → Edge Functions → Secrets, never in the client or shell command.

Run `npm test`. The integration suite is skipped unless every `SUPABASE_TEST_*` variable is present. It exercises owner/cashier identity, idempotent checkout, server-priced cash sale, cashier inventory denial, open-shift duplicate prevention, close reconciliation, and dashboard refresh data.
