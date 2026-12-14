-- Production branding update. Preserve store ID, slug, orders, receipts, and all financial records.
do $$
begin
  if not exists(select 1 from public.stores where slug='cafe-quantum') then
    raise exception 'Expected CAFFENO production store with slug cafe-quantum was not found';
  end if;
  update public.stores
  set name='CAFFENO', receipt_footer='Thank you for visiting CAFFENO!'
  where slug='cafe-quantum';
end $$;
