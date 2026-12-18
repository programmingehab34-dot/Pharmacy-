// Pharmeasy tenant-isolation and workflow regression test.
// Runs the real Supabase migrations against PGlite and exercises RLS + RPCs.
// Requires: npm install (in supabase/tests), then npm test.

import { PGlite } from '@electric-sql/pglite';
import { readFile } from 'node:fs/promises';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const repo = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '../..');
const baseFiles = [
  'supabase/schema.sql',
  'supabase/phase2.sql',
  'supabase/phase3.sql',
  'supabase/phase4.sql',
  'supabase/phase5_chat.sql',
  'supabase/phase6_order_notifications_perf.sql',
];
const tenantFiles = [
  'supabase/phase7_pharmeasy_foundation.sql',
  'supabase/phase8_pharmeasy_backfill.sql',
  'supabase/phase9_pharmeasy_security.sql',
  'supabase/phase10_pharmeasy_rpcs.sql',
  'supabase/phase11_pharmeasy_client_compat.sql',
  'supabase/phase12_pharmeasy_chat_rpc.sql',
];

const bootstrap = `
create role anon nologin;
create role authenticated nologin;
create role service_role nologin bypassrls;

create schema if not exists auth;
create table if not exists auth.users (
  id uuid primary key,
  email text,
  raw_user_meta_data jsonb default '{}'::jsonb
);
create or replace function auth.uid()
returns uuid language sql stable
as $$ select nullif(current_setting('request.jwt.claim.sub', true), '')::uuid $$;
create or replace function auth.role()
returns text language sql stable
as $$ select coalesce(nullif(current_setting('request.jwt.claim.role', true), ''), 'anon') $$;

create schema if not exists storage;
create table if not exists storage.buckets (
  id text primary key,
  name text not null,
  public boolean not null default false,
  file_size_limit bigint,
  allowed_mime_types text[]
);
create table if not exists storage.objects (
  id uuid primary key default gen_random_uuid(),
  bucket_id text not null references storage.buckets(id),
  name text not null,
  owner uuid,
  created_at timestamptz not null default now()
);
alter table storage.objects enable row level security;
create or replace function storage.foldername(p_name text)
returns text[] language sql immutable
as $$
  select case
    when p_name is null or p_name = '' then array[]::text[]
    else (string_to_array(p_name, '/'))[1:greatest(array_length(string_to_array(p_name, '/'), 1) - 1, 0)]
  end
$$;

grant usage on schema auth, storage to anon, authenticated;
grant select on auth.users to authenticated;
grant all on storage.buckets, storage.objects to authenticated;
grant select on storage.buckets, storage.objects to anon;
grant execute on function auth.uid() to anon, authenticated;
grant execute on function auth.role() to anon, authenticated;
grant execute on function storage.foldername(text) to anon, authenticated;
`;

const ids = {
  ownerA: '00000000-0000-0000-0000-000000000001',
  managerA: '00000000-0000-0000-0000-000000000002',
  ownerB: '00000000-0000-0000-0000-000000000003',
  customerA: '00000000-0000-0000-0000-000000000004',
  customerB: '00000000-0000-0000-0000-000000000005',
  platform: '00000000-0000-0000-0000-000000000006',
  staffB: '00000000-0000-0000-0000-000000000007',
};

const db = new PGlite();
await db.waitReady;

function fail(msg) { throw new Error(msg); }
function assert(cond, msg) { if (!cond) fail(msg); }
async function exec(sql) { await db.exec(sql); }
async function rows(sql) { return (await db.query(sql)).rows; }
async function resetSession() {
  await db.exec(`reset role; reset request.jwt.claim.sub; reset request.jwt.claim.role;`);
}
async function as(authId, role, fn) {
  await resetSession();
  if (role !== 'postgres') {
    await db.exec(`set role ${role};`);
    if (authId) await db.exec(`set request.jwt.claim.sub = '${authId}';`);
    await db.exec(`set request.jwt.claim.role = '${role}';`);
  }
  try { return await fn(); } finally { await resetSession(); }
}
async function expectError(label, fn, contains) {
  try {
    await fn();
  } catch (e) {
    const msg = e.message || String(e);
    if (contains && !msg.toLowerCase().includes(contains.toLowerCase())) {
      fail(`${label}: wrong error: ${msg}`);
    }
    console.log(`PASS ${label} (${msg.split('\n')[0]})`);
    return;
  }
  fail(`${label}: expected an error, but operation succeeded`);
}
async function expectNoRows(label, sql, authId, role = 'authenticated') {
  const result = await as(authId, role, () => db.query(sql));
  assert(result.rows.length === 0, `${label}: expected no affected rows, got ${result.rows.length}`);
  console.log(`PASS ${label} (0 rows)`);
}
async function expectCount(label, sql, expected, authId, role = 'authenticated') {
  const result = await as(authId, role, () => rows(sql));
  const n = Number(result[0].n);
  assert(n === expected, `${label}: expected ${expected}, got ${n}`);
  console.log(`PASS ${label}=${n}`);
}
async function expectEmpty(label, sql, authId, role = 'authenticated') {
  const result = await as(authId, role, () => rows(sql));
  assert(result.length === 0, `${label}: expected 0 rows, got ${result.length}`);
  console.log(`PASS ${label}=empty`);
}

try {
  await exec(bootstrap);
  for (const rel of baseFiles) await exec(await readFile(path.join(repo, rel), 'utf8'));
  console.log('base schema OK');

  // Seed accounts through the production auth trigger.
  await exec(`
    insert into auth.users (id, email, raw_user_meta_data) values
      ('${ids.ownerA}', 'owner-a@example.test', '{"name":"Owner A","phone":"111"}'),
      ('${ids.managerA}', 'manager-a@example.test', '{"name":"Manager A","phone":"112"}'),
      ('${ids.ownerB}', 'owner-b@example.test', '{"name":"Owner B","phone":"113"}'),
      ('${ids.customerA}', 'customer-a@example.test', '{"name":"Customer A","phone":"114"}'),
      ('${ids.customerB}', 'customer-b@example.test', '{"name":"Customer B","phone":"115"}'),
      ('${ids.platform}', 'platform@example.test', '{"name":"Platform Admin","phone":"116"}'),
      ('${ids.staffB}', 'staff-b@example.test', '{"name":"Staff B","phone":"117"}');
  `);
  await exec(`
    update public.profiles set role = 'admin' where email in ('owner-a@example.test','manager-a@example.test');
  `);

  // Existing single-tenant rows: phase8 must backfill these.
  await exec(`
    insert into public.addresses (user_id, label, city, district, street, phone)
    select id, 'home', 'صنعاء', 'حدة', 'شارع حدة', '777' from public.profiles where email='customer-a@example.test';
    insert into public.addresses (user_id, label, city, district, street, phone)
    select id, 'home', 'عدن', 'المنصورة', 'شارع الملك', '778' from public.profiles where email='customer-b@example.test';

    insert into public.cart_items (user_id, product_id, quantity)
    select p.id, (select id from public.products order by id limit 1), 1
    from public.profiles p where p.email='customer-a@example.test';

    insert into public.orders (user_id, status, subtotal, delivery_fee, total, address_text)
    select p.id, 'pending', 100, 10, 110, 'صنعاء - حدة'
    from public.profiles p where p.email='customer-a@example.test';

    insert into public.order_items (order_id, product_id, name, price, quantity)
    select o.id, (select id from public.products order by id limit 1), 'legacy item', 100, 1
    from public.orders o
    join public.profiles p on p.id=o.user_id
    where p.email='customer-a@example.test';

    insert into public.consultations (user_id, topic, notes, status)
    select p.id, 'legacy topic', 'legacy notes', 'pending'
    from public.profiles p where p.email='customer-a@example.test';

    insert into public.consultation_messages (consultation_id, sender, body)
    select c.id, 'user', 'legacy message'
    from public.consultations c
    join public.profiles p on p.id=c.user_id
    where p.email='customer-a@example.test';

    insert into public.prescriptions (user_id, notes, status)
    select p.id, 'legacy rx', 'pending'
    from public.profiles p where p.email='customer-a@example.test';

    insert into public.support_tickets (user_id, subject, message)
    select p.id, 'legacy ticket', 'legacy body'
    from public.profiles p where p.email='customer-a@example.test';
  `);
  console.log('legacy seed OK');

  for (const rel of tenantFiles) await exec(await readFile(path.join(repo, rel), 'utf8'));
  console.log('tenant migrations OK');

  const original = await rows(`select id from public.pharmacies where lower(slug)='alola-pharmacy'`);
  assert(original.length === 1, 'original pharmacy missing');
  const pidA = Number(original[0].id);
  console.log('original pharmacy', pidA);

  const backfill = await rows(`
    select
      (select count(*) from public.products where pharmacy_id is null)::int as products_missing,
      (select count(*) from public.orders where pharmacy_id is null)::int as orders_missing,
      (select count(*) from public.consultations where pharmacy_id is null)::int as consultations_missing,
      (select count(*) from public.prescriptions where pharmacy_id is null)::int as prescriptions_missing,
      (select count(*) from public.support_tickets where pharmacy_id is null)::int as tickets_missing,
      (select count(*) from public.cart_items where pharmacy_id is null)::int as cart_missing
  `);
  assert(Object.values(backfill[0]).every(v => Number(v) === 0), `backfill missing: ${JSON.stringify(backfill[0])}`);
  console.log('PASS legacy backfill');

  const memberA = await rows(`select pm.role, p.email from public.pharmacy_members pm join public.profiles p on p.id=pm.profile_id where pm.pharmacy_id=${pidA} order by p.email`);
  assert(memberA.length === 2, `expected 2 A members, got ${memberA.length}`);
  assert(memberA[0].role === 'owner' || memberA[1].role === 'owner', 'no owner mapped');
  console.log('PASS admin membership mapping', JSON.stringify(memberA));

  // Create a second approved pharmacy and its isolated data.
  const pidBRows = await rows(`
    insert into public.pharmacies (slug, name, status, owner_profile_id, approved_at)
    select 'pharmacy-b', 'Pharmacy B', 'approved', id, now()
    from public.profiles where email='owner-b@example.test'
    returning id
  `);
  const pidB = Number(pidBRows[0].id);
  await exec(`
    insert into public.pharmacy_settings (pharmacy_id, delivery_fee) values (${pidB}, 500);
    insert into public.pharmacy_members (pharmacy_id, profile_id, role, permissions, status, accepted_at)
    select ${pidB}, id, 'owner', '{}'::jsonb, 'active', now() from public.profiles where email='owner-b@example.test';
    insert into public.pharmacy_members (pharmacy_id, profile_id, role, permissions, status, accepted_at)
    select ${pidB}, id, 'staff', '{}'::jsonb, 'active', now() from public.profiles where email='staff-b@example.test';

    insert into public.products (pharmacy_id, name, description, price, category, stock, active)
    values (${pidB}, 'B product', 'B only', 50, 'فيتامينات', 10, true);

    insert into public.orders (user_id, pharmacy_id, status, subtotal, delivery_fee, total, address_text)
    select id, ${pidB}, 'pending', 50, 5, 55, 'عدن - المنصورة'
    from public.profiles where email='customer-b@example.test';

    insert into public.order_items (order_id, pharmacy_id, product_id, name, price, quantity)
    select o.id, ${pidB}, p.id, 'B item', 50, 1
    from public.orders o
    join public.profiles pr on pr.id=o.user_id
    cross join (select id from public.products where pharmacy_id=${pidB} limit 1) p
    where pr.email='customer-b@example.test';

    insert into public.consultations (user_id, pharmacy_id, topic, notes, status)
    select id, ${pidB}, 'B topic', 'B notes', 'pending'
    from public.profiles where email='customer-b@example.test';

    insert into public.consultation_messages (consultation_id, pharmacy_id, sender, body)
    select c.id, ${pidB}, 'user', 'B message'
    from public.consultations c join public.profiles p on p.id=c.user_id
    where p.email='customer-b@example.test';

    insert into public.prescriptions (user_id, pharmacy_id, notes, status)
    select id, ${pidB}, 'B rx', 'pending'
    from public.profiles where email='customer-b@example.test';

    insert into public.support_tickets (user_id, pharmacy_id, subject, message)
    select id, ${pidB}, 'B ticket', 'B body'
    from public.profiles where email='customer-b@example.test';

    insert into public.platform_admins (profile_id, role)
    select id, 'super_admin' from public.profiles where email='platform@example.test';
  `);
  console.log('second tenant OK', pidB);

  const profileIds = Object.fromEntries((await rows(`select email,id from public.profiles`)).map(r => [r.email, Number(r.id)]));
  const idsByEmail = {
    ownerA: profileIds['owner-a@example.test'],
    managerA: profileIds['manager-a@example.test'],
    ownerB: profileIds['owner-b@example.test'],
    customerA: profileIds['customer-a@example.test'],
    customerB: profileIds['customer-b@example.test'],
    platform: profileIds['platform@example.test'],
    staffB: profileIds['staff-b@example.test'],
  };

  const orderA = Number((await rows(`select id from public.orders where pharmacy_id=${pidA} limit 1`))[0].id);
  const orderB = Number((await rows(`select id from public.orders where pharmacy_id=${pidB} limit 1`))[0].id);
  const productA = Number((await rows(`select id from public.products where pharmacy_id=${pidA} limit 1`))[0].id);
  const productB = Number((await rows(`select id from public.products where pharmacy_id=${pidB} limit 1`))[0].id);
  const consultA = Number((await rows(`select id from public.consultations where pharmacy_id=${pidA} limit 1`))[0].id);
  const consultB = Number((await rows(`select id from public.consultations where pharmacy_id=${pidB} limit 1`))[0].id);
  const rxA = Number((await rows(`select id from public.prescriptions where pharmacy_id=${pidA} limit 1`))[0].id);
  const rxB = Number((await rows(`select id from public.prescriptions where pharmacy_id=${pidB} limit 1`))[0].id);

  await expectCount('ownerA sees only A orders', `select count(*)::int n from public.orders`, 1, ids.ownerA);
  await expectCount('ownerB sees only B orders', `select count(*)::int n from public.orders`, 1, ids.ownerB);
  await expectCount('customerA sees only own orders', `select count(*)::int n from public.orders`, 1, ids.customerA);
  await expectCount('customerA cannot see B order', `select count(*)::int n from public.orders where id=${orderB}`, 0, ids.customerA);
  await expectCount('ownerA cannot see B order', `select count(*)::int n from public.orders where id=${orderB}`, 0, ids.ownerA);
  await expectCount('ownerA cannot see B consultation', `select count(*)::int n from public.consultations where id=${consultB}`, 0, ids.ownerA);
  await expectCount('ownerA cannot see B prescription', `select count(*)::int n from public.prescriptions where id=${rxB}`, 0, ids.ownerA);
  await expectCount('ownerA sees own consultation', `select count(*)::int n from public.consultations where id=${consultA}`, 1, ids.ownerA);
  await expectCount('ownerA sees own prescription', `select count(*)::int n from public.prescriptions where id=${rxA}`, 1, ids.ownerA);
  await expectCount('platform sees both orders', `select count(*)::int n from public.orders`, 2, ids.platform);
  await expectCount('platform sees both prescriptions', `select count(*)::int n from public.prescriptions`, 2, ids.platform);

  await expectNoRows('ownerA cannot update B order', `update public.orders set status='confirmed' where id=${orderB} returning id`, ids.ownerA);
  await expectNoRows('ownerA cannot update B product', `update public.products set name='hacked' where id=${productB} returning id`, ids.ownerA);
  await expectError('customerA cannot change own role', () => as(ids.customerA, 'authenticated', () => exec(`update public.profiles set role='admin' where id=${idsByEmail.customerA}`)), 'not allowed');
  await expectError('ownerA cannot insert platform admin', () => as(ids.ownerA, 'authenticated', () => exec(`insert into public.platform_admins(profile_id,role) values (${idsByEmail.ownerA},'super_admin')`)), 'permission denied');
  await expectError('ownerA cannot change membership', () => as(ids.ownerA, 'authenticated', () => exec(`update public.pharmacy_members set role='owner' where pharmacy_id=${pidB} and profile_id=${idsByEmail.ownerB}`)), 'permission denied');

  const directUpdate = await as(ids.ownerA, 'authenticated', () => db.query(`update public.orders set status='confirmed' where id=${orderA} returning id`));
  assert(directUpdate.rows.length === 0, 'direct owner order update should affect 0 rows');
  console.log('PASS direct order update denied');

  await expectCount('ownerA sees own product', `select count(*)::int n from public.products where id=${productA}`, 1, ids.ownerA);
  await expectCount('ownerA cannot see B prescription row via relationships', `select count(*)::int n from public.prescriptions where pharmacy_id=${pidB}`, 0, ids.ownerA);

  // Storage isolation.
  await exec(`
    insert into storage.objects (bucket_id, name) values
      ('prescriptions', 'pharmacy/${pidA}/customer/${idsByEmail.customerA}/${rxA}/a.jpg'),
      ('prescriptions', 'pharmacy/${pidB}/customer/${idsByEmail.customerB}/${rxB}/b.jpg'),
      ('chat-media', 'pharmacy/${pidA}/consultation/${consultA}/a.wav'),
      ('chat-media', 'pharmacy/${pidB}/consultation/${consultB}/b.wav'),
      ('pharmacy-documents', 'pharmacy/${pidA}/documents/license.pdf'),
      ('pharmacy-documents', 'pharmacy/${pidB}/documents/license.pdf');
  `);
  await expectCount('customerA sees own prescription object', `select count(*)::int n from storage.objects where bucket_id='prescriptions' and name like '%/customer/${idsByEmail.customerA}/%'`, 1, ids.customerA);
  await expectCount('customerA cannot see B prescription object', `select count(*)::int n from storage.objects where bucket_id='prescriptions' and name like '%/customer/${idsByEmail.customerB}/%'`, 0, ids.customerA);
  await expectCount('ownerA sees own prescription object', `select count(*)::int n from storage.objects where bucket_id='prescriptions' and name like 'pharmacy/${pidA}/%'`, 1, ids.ownerA);
  await expectCount('ownerA cannot see B prescription object', `select count(*)::int n from storage.objects where bucket_id='prescriptions' and name like 'pharmacy/${pidB}/%'`, 0, ids.ownerA);
  await expectCount('ownerA sees own chat object', `select count(*)::int n from storage.objects where bucket_id='chat-media' and name like 'pharmacy/${pidA}/%'`, 1, ids.ownerA);
  await expectCount('ownerA cannot see B chat object', `select count(*)::int n from storage.objects where bucket_id='chat-media' and name like 'pharmacy/${pidB}/%'`, 0, ids.ownerA);
  await expectCount('ownerA sees own document', `select count(*)::int n from storage.objects where bucket_id='pharmacy-documents' and name like 'pharmacy/${pidA}/%'`, 1, ids.ownerA);
  await expectCount('ownerA cannot see B document', `select count(*)::int n from storage.objects where bucket_id='pharmacy-documents' and name like 'pharmacy/${pidB}/%'`, 0, ids.ownerA);

  // Public marketplace.
  await expectCount('anon sees approved pharmacies', `select count(*)::int n from public.pharmacies where status='approved'`, 2, null, 'anon');
  await expectError('anon cannot see orders', () => as(null, 'anon', () => rows(`select count(*)::int n from public.orders`)), 'permission denied');


  // ----------------------------------------------------------
  // Phase 10 RPC and compatibility tests
  // ----------------------------------------------------------
  console.log('--- Phase 10 RPC tests ---');

  // Legacy clients omitting pharmacy_id must land on the original tenant.
  const compatConsult = await as(ids.customerA, 'authenticated', () => rows(`
    insert into public.consultations (user_id, topic, notes)
    values (${idsByEmail.customerA}, 'compat consult', 'no pharmacy id')
    returning id, pharmacy_id
  `));
  assert(Number(compatConsult[0].pharmacy_id) === pidA, 'legacy consultation not defaulted to A');
  const compatConsultId = Number(compatConsult[0].id);
  const compatMessage = await as(ids.customerA, 'authenticated', () => rows(`
    insert into public.consultation_messages (consultation_id, sender, body)
    values (${compatConsultId}, 'user', 'compat message')
    returning pharmacy_id, sender_profile_id
  `));
  assert(Number(compatMessage[0].pharmacy_id) === pidA, 'legacy message tenant missing');
  assert(Number(compatMessage[0].sender_profile_id) === idsByEmail.customerA, 'message sender profile missing');
  console.log('PASS legacy consultation/message tenant defaults');

  const compatRx = await as(ids.customerA, 'authenticated', () => rows(`
    insert into public.prescriptions (user_id, notes)
    values (${idsByEmail.customerA}, 'compat rx')
    returning id, pharmacy_id
  `));
  assert(Number(compatRx[0].pharmacy_id) === pidA, 'legacy prescription not defaulted to A');
  const compatTicket = await as(ids.customerA, 'authenticated', () => rows(`
    insert into public.support_tickets (user_id, subject, message)
    values (${idsByEmail.customerA}, 'compat ticket', 'compat body')
    returning id, pharmacy_id
  `));
  assert(Number(compatTicket[0].pharmacy_id) === pidA, 'legacy ticket not defaulted to A');
  const compatProduct = await as(ids.ownerA, 'authenticated', () => rows(`
    insert into public.products (name, price, category, stock)
    values ('compat product', 12, 'فيتامينات', 7)
    returning id, pharmacy_id
  `));
  assert(Number(compatProduct[0].pharmacy_id) === pidA, 'legacy product not defaulted to A');
  await expectError('ownerB cannot create product without tenant', () => as(ids.ownerB, 'authenticated', () => rows(`
    insert into public.products (name, price, category, stock)
    values ('wrong tenant product', 12, 'فيتامينات', 7)
    returning id
  `)), 'row-level security');
  console.log('PASS legacy tenant defaults and tenant write isolation');

  // Cart and checkout.
  const addrA = Number((await rows(`select id from public.addresses where user_id=${idsByEmail.customerA} limit 1`))[0].id);
  const addrB = Number((await rows(`select id from public.addresses where user_id=${idsByEmail.customerB} limit 1`))[0].id);
  await as(ids.customerA, 'authenticated', () => exec(`delete from public.cart_items where user_id=${idsByEmail.customerA}`));
  const stockBefore = Number((await rows(`select stock from public.products where id=${productA}`))[0].stock);
  await as(ids.customerA, 'authenticated', () => exec(`select public.add_to_cart(${productA}, 2)`));
  await expectError('cross-pharmacy cart rejected', () => as(ids.customerA, 'authenticated', () => exec(`select public.add_to_cart(${productB}, 1)`)), 'CART_PHARMACY_MISMATCH');
  console.log('PASS cart tenant lock');

  const checkoutRows = await as(ids.customerA, 'authenticated', () => rows(`select public.checkout(${addrA}, 'cash', 'rpc test', 'rpc-test-1') as id`));
  const rpcOrder = Number(checkoutRows[0].id);
  const rpcOrderRow = (await rows(`select pharmacy_id, status, total, client_order_id from public.orders where id=${rpcOrder}`))[0];
  assert(Number(rpcOrderRow.pharmacy_id) === pidA, 'checkout order tenant wrong');
  assert(rpcOrderRow.status === 'pending', 'checkout status wrong');
  assert(rpcOrderRow.client_order_id === 'rpc-test-1', 'checkout idempotency key missing');
  const stockAfter = Number((await rows(`select stock from public.products where id=${productA}`))[0].stock);
  assert(stockBefore - stockAfter === 2, `checkout stock delta expected 2, got ${stockBefore-stockAfter}`);
  const movement = await rows(`select delta, reason, pharmacy_id from public.inventory_movements where order_id=${rpcOrder} and reason='order_created'`);
  assert(movement.length === 1 && Number(movement[0].delta) === -2, 'checkout inventory movement wrong');
  const cartLeft = await as(ids.customerA, 'authenticated', () => rows(`select count(*)::int n from public.cart_items`));
  assert(Number(cartLeft[0].n) === 0, 'cart not cleared after checkout');
  const checkoutAgain = await as(ids.customerA, 'authenticated', () => rows(`select public.checkout(${addrA}, 'cash', '', 'rpc-test-1') as id`));
  assert(Number(checkoutAgain[0].id) === rpcOrder, 'checkout idempotency failed');
  console.log('PASS checkout tenant, stock, movement and idempotency');

  // The 3-argument wrapper still works.
  await as(ids.customerA, 'authenticated', () => exec(`select public.add_to_cart(${productA}, 1)`));
  const wrapperRows = await as(ids.customerA, 'authenticated', () => rows(`select public.checkout(${addrA}, 'cash', 'wrapper') as id`));
  const wrapperOrder = Number(wrapperRows[0].id);
  assert((await rows(`select pharmacy_id from public.orders where id=${wrapperOrder}`))[0].pharmacy_id !== null, '3-arg checkout tenant missing');
  console.log('PASS 3-argument checkout wrapper');

  // Customer cancellation + exact stock restoration.
  const stockBeforeCancel = Number((await rows(`select stock from public.products where id=${productA}`))[0].stock);
  await as(ids.customerA, 'authenticated', () => exec(`select public.set_order_status(${rpcOrder}, 'cancelled', 'changed mind')`));
  const cancelled = (await rows(`select status, status_reason from public.orders where id=${rpcOrder}`))[0];
  assert(cancelled.status === 'cancelled', 'customer cancellation failed');
  assert(cancelled.status_reason === 'changed mind', 'cancellation reason missing');
  const stockAfterCancel = Number((await rows(`select stock from public.products where id=${productA}`))[0].stock);
  assert(stockAfterCancel - stockBeforeCancel === 2, `stock restore expected 2, got ${stockAfterCancel-stockBeforeCancel}`);
  assert((await rows(`select count(*)::int n from public.inventory_movements where order_id=${rpcOrder} and reason='order_cancelled'`))[0].n === 1, 'cancellation movement missing');
  await expectError('double cancel rejected', () => as(ids.customerA, 'authenticated', () => exec(`select public.set_order_status(${rpcOrder}, 'cancelled', 'again')`)), 'ORDER_ALREADY_CANCELLED');
  await expectError('customer cannot confirm order', () => as(ids.customerA, 'authenticated', () => exec(`select public.set_order_status(${wrapperOrder}, 'confirmed', '')`)), 'FORBIDDEN');
  console.log('PASS customer cancellation lock and stock restoration');

  // Pharmacy state machine.
  await as(ids.ownerA, 'authenticated', () => exec(`select public.set_order_status(${wrapperOrder}, 'confirmed', 'accepted')`));
  await expectError('customer cannot cancel confirmed order', () => as(ids.customerA, 'authenticated', () => exec(`select public.set_order_status(${wrapperOrder}, 'cancelled', 'late')`)), 'ORDER_ALREADY_CONFIRMED');
  await expectError('cross-tenant order update rejected', () => as(ids.ownerB, 'authenticated', () => exec(`select public.set_order_status(${wrapperOrder}, 'preparing', '')`)), 'FORBIDDEN');
  await as(ids.ownerA, 'authenticated', () => exec(`select public.set_order_status(${wrapperOrder}, 'preparing', '')`));
  await as(ids.ownerA, 'authenticated', () => exec(`select public.set_order_status(${wrapperOrder}, 'shipped', '')`));
  await as(ids.ownerA, 'authenticated', () => exec(`select public.set_order_status(${wrapperOrder}, 'delivered', '')`));
  await expectError('invalid backward transition rejected', () => as(ids.ownerA, 'authenticated', () => exec(`select public.set_order_status(${wrapperOrder}, 'confirmed', '')`)), 'INVALID_TRANSITION');
  console.log('PASS validated order transition matrix');

  // Platform admin can cancel a pending order.
  await as(ids.customerA, 'authenticated', () => exec(`select public.add_to_cart(${productA}, 1)`));
  const platformOrderRows = await as(ids.customerA, 'authenticated', () => rows(`select public.checkout(${addrA}, 'cash', '', 'rpc-test-platform') as id`));
  const platformOrder = Number(platformOrderRows[0].id);
  await as(ids.platform, 'authenticated', () => exec(`select public.set_order_status(${platformOrder}, 'cancelled', 'platform intervention')`));
  assert((await rows(`select status from public.orders where id=${platformOrder}`))[0].status === 'cancelled', 'platform cancellation failed');
  console.log('PASS platform order intervention');

  // Chat receipts.
  await as(ids.customerA, 'authenticated', () => exec(`select public.mark_consultation_read(${compatConsultId}, false)`));
  await as(ids.ownerA, 'authenticated', () => exec(`select public.mark_consultation_read(${compatConsultId}, true)`));
  await expectError('other tenant cannot mark chat read as pharmacist', () => as(ids.ownerB, 'authenticated', () => exec(`select public.mark_consultation_read(${compatConsultId}, true)`)), 'FORBIDDEN');
  console.log('PASS tenant chat read receipts');

  // Consultation status RPC replaces the removed direct UPDATE policy.
  await as(ids.ownerA, 'authenticated', () => exec(`select public.set_consultation_status(${compatConsultId}, 'accepted', 'we will help')`));
  assert((await rows(`select status from public.consultations where id=${compatConsultId}`))[0].status === 'accepted', 'consultation status RPC failed');
  await expectError('other tenant cannot change consultation status', () => as(ids.ownerB, 'authenticated', () => exec(`select public.set_consultation_status(${compatConsultId}, 'completed', '')`)), 'FORBIDDEN');
  console.log('PASS tenant consultation status RPC');

  // Prescription review.
  const compatRxId = Number(compatRx[0].id);
  await as(ids.ownerA, 'authenticated', () => exec(`select public.review_prescription(${compatRxId}, 'approved', 'looks good')`));
  const rxRow = (await rows(`select status, review_note, reviewed_by from public.prescriptions where id=${compatRxId}`))[0];
  assert(rxRow.status === 'approved' && rxRow.review_note === 'looks good', 'prescription review failed');
  await expectError('other tenant cannot review prescription', () => as(ids.ownerB, 'authenticated', () => exec(`select public.review_prescription(${compatRxId}, 'rejected', 'no')`)), 'FORBIDDEN');
  console.log('PASS tenant prescription review');

  // Support status.
  const compatTicketId = Number(compatTicket[0].id);
  await as(ids.ownerA, 'authenticated', () => exec(`select public.set_support_ticket_status(${compatTicketId}, 'in_progress', 'working')`));
  assert((await rows(`select status from public.support_tickets where id=${compatTicketId}`))[0].status === 'in_progress', 'support status update failed');
  await expectError('other tenant cannot update ticket', () => as(ids.ownerB, 'authenticated', () => exec(`select public.set_support_ticket_status(${compatTicketId}, 'closed', 'no')`)), 'FORBIDDEN');
  console.log('PASS tenant support workflow');

  // Inventory adjustment.
  const invBefore = Number((await rows(`select stock from public.products where id=${productA}`))[0].stock);
  const invAfter = Number((await as(ids.ownerA, 'authenticated', () => rows(`select public.adjust_inventory(${pidA}, ${productA}, 5, 'restock', 'delivery') as stock`)))[0].stock);
  assert(invAfter === invBefore + 5, 'inventory adjustment failed');
  await expectError('other tenant cannot adjust inventory', () => as(ids.ownerB, 'authenticated', () => exec(`select public.adjust_inventory(${pidA}, ${productA}, 1, 'restock', '')`)), 'FORBIDDEN');
  console.log('PASS tenant inventory adjustment');

  // Dashboard counts.
  const dashA = await as(ids.ownerA, 'authenticated', () => rows(`select public.pharmacy_dashboard_counts(${pidA}) as c`));
  assert(dashA[0].c, 'pharmacy dashboard empty');
  assert(Number(dashA[0].c.pending_orders) >= 0, 'dashboard pending orders missing');
  await expectError('other tenant cannot read dashboard', () => as(ids.ownerB, 'authenticated', () => rows(`select public.pharmacy_dashboard_counts(${pidA})`)), 'FORBIDDEN');
  const dashCompat = await as(ids.ownerA, 'authenticated', () => rows(`select public.admin_dashboard_counts() as c`));
  assert(dashCompat[0].c, 'compat dashboard empty');
  const dashPlatform = await as(ids.platform, 'authenticated', () => rows(`select public.platform_dashboard_counts() as c`));
  assert(Number(dashPlatform[0].c.pharmacies_total) >= 2, 'platform dashboard wrong');
  console.log('PASS pharmacy and platform dashboard counts');

  // Lifecycle: create owner C, create pharmacy, submit, approve, suspend, reactivate, archive.
  await exec(`
    insert into auth.users (id, email, raw_user_meta_data)
    values ('00000000-0000-0000-0000-000000000008', 'owner-c@example.test', '{"name":"Owner C","phone":"118"}');
  `);
  const ownerCId = Number((await rows(`select id from public.profiles where email='owner-c@example.test'`))[0].id);
  const createdRows = await as(ids.platform, 'authenticated', () => rows(`
    select public.create_pharmacy('pharmacy-c', 'Pharmacy C', ${ownerCId}, 'c@example.test', '119', 'صنعاء', null, null) as id
  `));
  const pidC = Number(createdRows[0].id);
  assert(pidC > 0, 'create pharmacy failed');
  assert((await rows(`select status from public.pharmacies where id=${pidC}`))[0].status === 'draft', 'new pharmacy not draft');
  assert((await rows(`select role,status from public.pharmacy_members where pharmacy_id=${pidC} and profile_id=${ownerCId}`))[0].role === 'owner', 'new pharmacy owner missing');

  await as('00000000-0000-0000-0000-000000000008', 'authenticated', () => exec(`select public.submit_pharmacy_for_review(${pidC})`));
  assert((await rows(`select status from public.pharmacies where id=${pidC}`))[0].status === 'pending_review', 'submit review failed');
  await expectError('pharmacy cannot approve itself', () => as('00000000-0000-0000-0000-000000000008', 'authenticated', () => exec(`select public.review_pharmacy(${pidC}, 'approved', '')`)), 'FORBIDDEN');
  await as(ids.platform, 'authenticated', () => exec(`select public.review_pharmacy(${pidC}, 'approved', 'verified')`));
  assert((await rows(`select status from public.pharmacies where id=${pidC}`))[0].status === 'approved', 'approval failed');
  await as(ids.platform, 'authenticated', () => exec(`select public.suspend_pharmacy(${pidC}, 'temporary')`));
  assert((await rows(`select status from public.pharmacies where id=${pidC}`))[0].status === 'suspended', 'suspend failed');
  await as(ids.platform, 'authenticated', () => exec(`select public.reactivate_pharmacy(${pidC}, 'ok')`));
  assert((await rows(`select status from public.pharmacies where id=${pidC}`))[0].status === 'approved', 'reactivate failed');
  await as(ids.platform, 'authenticated', () => exec(`select public.archive_pharmacy(${pidC}, 'closed')`));
  assert((await rows(`select status from public.pharmacies where id=${pidC}`))[0].status === 'archived', 'archive failed');
  console.log('PASS pharmacy lifecycle and self-approval denial');

  // Profile/settings update, membership transfer.
  const pidCBefore = Number((await rows(`select count(*)::int n from public.audit_logs where pharmacy_id=${pidC}`))[0].n);
  assert(pidCBefore >= 4, 'lifecycle audit rows missing');
  await as('00000000-0000-0000-0000-000000000008', 'authenticated', () => exec(`select public.update_pharmacy_profile(${pidC}, '{"name":"Pharmacy C Plus","description":"updated"}'::jsonb)`));
  assert((await rows(`select name from public.pharmacies where id=${pidC}`))[0].name === 'Pharmacy C Plus', 'profile update failed');
  await as('00000000-0000-0000-0000-000000000008', 'authenticated', () => exec(`select public.update_pharmacy_settings(${pidC}, '{"delivery_fee":250,"accepting_orders":false}'::jsonb)`));
  const settingsC = (await rows(`select delivery_fee, accepting_orders from public.pharmacy_settings where pharmacy_id=${pidC}`))[0];
  assert(Number(settingsC.delivery_fee) === 250 && settingsC.accepting_orders === false, 'settings update failed');

  await exec(`insert into public.pharmacy_members (pharmacy_id, profile_id, role, status, accepted_at) values (${pidC}, ${idsByEmail.ownerA}, 'staff', 'active', now())`);
  await as('00000000-0000-0000-0000-000000000008', 'authenticated', () => exec(`select public.transfer_pharmacy_ownership(${pidC}, ${idsByEmail.ownerA})`));
  assert((await rows(`select role from public.pharmacy_members where pharmacy_id=${pidC} and profile_id=${idsByEmail.ownerA}`))[0].role === 'owner', 'ownership transfer failed');
  assert((await rows(`select role from public.pharmacy_members where pharmacy_id=${pidC} and profile_id=${ownerCId}`))[0].role === 'manager', 'old owner not demoted');
  await expectError('non-owner cannot update membership', () => as('00000000-0000-0000-0000-000000000008', 'authenticated', () => exec(`select public.update_pharmacy_member(${pidC}, ${idsByEmail.ownerA}, 'manager', '{}'::jsonb, 'active')`)), 'FORBIDDEN');
  console.log('PASS pharmacy profile/settings and ownership transfer');

  // Delivery address visibility and support reply RPC.
  const addrRowsA = await as(ids.ownerA, 'authenticated', () => rows(`select id from public.addresses where user_id=${idsByEmail.customerA}`));
  assert(addrRowsA.length >= 1, 'pharmacy staff cannot read delivery address of own customer');
  const addrRowsB = await as(ids.ownerA, 'authenticated', () => rows(`select id from public.addresses where user_id=${idsByEmail.customerB}`));
  assert(addrRowsB.length === 0, 'pharmacy staff can read other tenant customer address');
  const addrRowsOwnB = await as(ids.customerB, 'authenticated', () => rows(`select id from public.addresses where user_id=${idsByEmail.customerB}`));
  assert(addrRowsOwnB.length >= 1, 'customer cannot read own address');
  console.log('PASS tenant delivery address visibility');

  await as(ids.ownerA, 'authenticated', () => exec(`select public.reply_to_support_ticket(${compatTicketId}, 'تمت المتابعة')`));
  const repliedTicket = (await rows(`select status, assigned_to from public.support_tickets where id=${compatTicketId}`))[0];
  assert(repliedTicket.status === 'in_progress', 'support reply did not move ticket to in_progress');
  assert(Number(repliedTicket.assigned_to) === idsByEmail.ownerA, 'support reply did not assign ticket');
  const supportNotice = await rows(`select count(*)::int n from public.notifications where user_id=${idsByEmail.customerA} and pharmacy_id=${pidA} and type='support'`);
  assert(Number(supportNotice[0].n) >= 1, 'support reply notification missing');
  await expectError('other tenant cannot reply to ticket', () => as(ids.ownerB, 'authenticated', () => exec(`select public.reply_to_support_ticket(${compatTicketId}, 'no')`)), 'FORBIDDEN');
  console.log('PASS tenant support reply RPC');

  // Re-run tenant migrations to prove idempotency.
  for (const rel of tenantFiles) await exec(await readFile(path.join(repo, rel), 'utf8'));
  console.log('PASS tenant migrations re-run');
  await expectCount('ownerA still sees only A orders after re-run', `select count(*)::int n from public.orders`, 4, ids.ownerA);

  console.log('ALL TESTS PASSED');
  process.exit(0);
} catch (e) {
  console.error('TEST FAILED');
  console.error(e.message);
  console.error(e.detail || '');
  console.error(e.hint || '');
  process.exit(1);
}