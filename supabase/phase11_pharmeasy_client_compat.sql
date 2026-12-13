-- ============================================================
--  Pharmeasy — Phase 11: Client compatibility policies and RPCs
--
--  Run after phase10_pharmeasy_rpcs.sql.
--
--  Phase 9 deliberately removed direct writes from pharmacy clients.
--  The admin web still needs two operations that are safe to expose:
--    - reading a customer address only when that customer has an order
--      with the staff member's pharmacy (delivery workflow);
--    - replying to a support ticket, which creates the customer
--      notification inside a security-definer RPC.
--
--  Additive and idempotent.
-- ============================================================

-- ------------------------------------------------------------
-- 0) Preconditions
-- ------------------------------------------------------------
do $$
begin
  if to_regclass('public.pharmacies') is null
     or to_regclass('public.pharmacy_members') is null
     or to_regclass('public.addresses') is null
     or to_regclass('public.orders') is null then
    raise exception 'Run phase7–phase10 before phase11_pharmeasy_client_compat.sql.';
  end if;
end $$;

-- ------------------------------------------------------------
-- 1) Delivery address visibility
-- ------------------------------------------------------------
create or replace function public.can_view_customer_address(p_profile_id bigint)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select public.is_platform_admin()
    or exists (
      select 1
      from public.orders o
      join public.pharmacy_members pm on pm.pharmacy_id = o.pharmacy_id
      where o.user_id = p_profile_id
        and pm.profile_id = public.current_profile_id()
        and pm.status = 'active'
        and public.has_pharmacy_permission(o.pharmacy_id, 'orders.view')
    );
$$;

revoke all on function public.can_view_customer_address(bigint) from public;
grant execute on function public.can_view_customer_address(bigint) to authenticated;

drop policy if exists addresses_pharmacy_staff_read on public.addresses;
create policy addresses_pharmacy_staff_read on public.addresses
  for select to authenticated
  using (public.can_view_customer_address(user_id));

-- ------------------------------------------------------------
-- 2) Support reply RPC
-- ------------------------------------------------------------
create or replace function public.reply_to_support_ticket(
  p_ticket_id bigint,
  p_body text
)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_user bigint := public.current_profile_id();
  v_owner bigint;
  v_pharmacy_id bigint;
  v_status text;
  v_subject text;
  v_body text := btrim(coalesce(p_body, ''));
begin
  if v_user is null then
    raise exception 'AUTH_REQUIRED';
  end if;
  if v_body = '' then
    raise exception 'EMPTY_REPLY';
  end if;

  select st.user_id, st.pharmacy_id, st.status, st.subject
    into v_owner, v_pharmacy_id, v_status, v_subject
    from public.support_tickets st
   where st.id = p_ticket_id
   for update;

  if not found then
    raise exception 'SUPPORT_TICKET_NOT_FOUND';
  end if;

  if not public.is_platform_admin() then
    if v_pharmacy_id is null
       or not public.is_pharmacy_member(v_pharmacy_id)
       or not public.has_pharmacy_permission(v_pharmacy_id, 'support.reply') then
      raise exception 'FORBIDDEN';
    end if;
  end if;

  if v_status = 'open' then
    update public.support_tickets
       set status = 'in_progress',
           assigned_to = coalesce(assigned_to, v_user),
           updated_at = now()
     where id = p_ticket_id;
  else
    update public.support_tickets
       set assigned_to = coalesce(assigned_to, v_user),
           updated_at = now()
     where id = p_ticket_id;
  end if;

  insert into public.notifications (
    user_id, pharmacy_id, type, title, body, data
  )
  values (
    v_owner,
    v_pharmacy_id,
    'support',
    'رد على تذكرتك: ' || left(coalesce(v_subject, ''), 120),
    left(v_body, 1000),
    jsonb_build_object(
      'ticket_id', p_ticket_id,
      'status', case when v_status = 'open' then 'in_progress' else v_status end
    )
  );

  perform public.write_audit_log(
    v_pharmacy_id,
    'support.replied',
    'support_ticket',
    p_ticket_id::text,
    jsonb_build_object('status', v_status),
    jsonb_build_object(
      'status', case when v_status = 'open' then 'in_progress' else v_status end,
      'reply_length', length(v_body)
    )
  );
end;
$$;

revoke all on function public.reply_to_support_ticket(bigint, text) from public;
grant execute on function public.reply_to_support_ticket(bigint, text) to authenticated;

notify pgrst, 'reload schema';
