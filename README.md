# HADI POS Lite — Online Orders

Run `npm install`, copy `.env.example` to `.env`, then apply `supabase/migrations/001_online_orders.sql` in the Supabase SQL editor (or through the Supabase CLI). Start locally with `npm run dev`.

The customer link is `/order/<store-slug>`; it requires no account. The staff console is `/staff/online-orders` and uses Supabase Auth. Add a matching `profiles` row for each authenticated staff user.

Security model: anonymous clients can call only `public_storefront` and `submit_online_order`; pricing and availability are re-read in the database. Order submission is idempotent through a client request UUID, rate-limited per hashed forwarded IP, and locked per store during sequence allocation. The pause state is checked inside the submission transaction. Payment defaults to `unpaid`; this module never marks customer orders paid.
