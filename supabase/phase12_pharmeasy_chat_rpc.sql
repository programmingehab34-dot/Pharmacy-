-- ============================================================
--  Pharmeasy — Phase 12: Consultation status RPC
--
--  Run after phase11_pharmeasy_client_compat.sql.
--  The admin web used to update consultations directly. Phase 9
--  removed that write policy; this RPC is the safe replacement.
-- ============================================================

create or replace function public.set_consultation_status(
  p_consultation_id bigint,
  p_status text,
  p_note text default ''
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
  v_old text;
  v_note text := btrim(coalesce(p_note, ''));
begin
  if v_user is null then
    raise exception 'AUTH_REQUIRED';
  end if;
  if p_status not in ('pending', 'accepted', 'completed', 'cancelled') then
    raise exception 'INVALID_STATUS';
  end if;

  select c.user_id, c.pharmacy_id, c.status
    into v_owner, v_pharmacy_id, v_old
    from public.consultations c
   where c.id = p_consultation_id
   for update;

  if not found then
    raise exception 'CONSULTATION_NOT_FOUND';
  end if;

  if not public.is_platform_admin() then
    if v_pharmacy_id is null
       or not public.is_pharmacy_member(v_pharmacy_id)
       or not public.has_pharmacy_permission(v_pharmacy_id, 'chat.reply') then
      raise exception 'FORBIDDEN';
    end if;
  end if;

  if p_status = v_old then
    return;
  end if;

  update public.consultations
     set status = p_status,
         notes = case when v_note <> '' then v_note else notes end,
         updated_at = now()
   where id = p_consultation_id;

  insert into public.notifications (
    user_id, pharmacy_id, type, title, body, data
  )
  values (
    v_owner,
    v_pharmacy_id,
    'consultation',
    'تحديث حالة الاستشارة #' || p_consultation_id,
    case p_status
      when 'accepted' then 'تم قبول استشارتك وسيتواصل معك الصيدلاني.'
      when 'completed' then 'اكتملت استشارتك. شكراً لاستخدامك Pharmeasy.'
      when 'cancelled' then 'أُلغيت الاستشارة.'
      when 'pending' then 'استشارتك بانتظار المراجعة.'
      else 'تم تحديث حالة استشارتك.'
    end,
    jsonb_build_object('consultation_id', p_consultation_id, 'status', p_status)
  );

  perform public.write_audit_log(
    v_pharmacy_id,
    'consultation.status_changed',
    'consultation',
    p_consultation_id::text,
    jsonb_build_object('status', v_old),
    jsonb_build_object('status', p_status, 'note', v_note)
  );
end;
$$;

revoke all on function public.set_consultation_status(bigint, text, text) from public;
grant execute on function public.set_consultation_status(bigint, text, text) to authenticated;

notify pgrst, 'reload schema';
