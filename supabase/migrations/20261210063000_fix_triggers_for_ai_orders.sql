-- Fix triggers to safely handle AI subscription orders (no student_id/course_id)
-- Previously trg_notify_payment would pass NULL student_id to create_notification,
-- and process_paid_course_order would attempt enrollment with NULL course_id.

CREATE OR REPLACE FUNCTION private.process_paid_course_order()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO ''
AS $function$
declare
  v_course public.courses%rowtype;
  v_academy numeric(14,2);
  v_instructor numeric(14,2);
begin
  -- AI subscription orders have no course enrollment / instructor split; that
  -- flow lives entirely inside approve_ai_subscription_order().
  if new.order_type = 'ai_subscription' then
    return new;
  end if;

  if new.status = 'paid' and old.status is distinct from 'paid' then
    select * into v_course from public.courses where id = new.course_id;
    if not found or v_course.status <> 'published' then
      raise exception 'Course is not available for enrollment';
    end if;

    insert into public.enrollments(student_id, course_id, status)
    values(new.student_id, new.course_id, 'active')
    on conflict do nothing;

    v_academy := round(new.amount * v_course.academy_commission_rate / 100, 2);
    v_instructor := new.amount - v_academy;

    insert into public.instructor_wallets(instructor_id, currency)
    values(v_course.instructor_id, new.currency)
    on conflict (instructor_id) do nothing;

    if not exists (
      select 1 from public.wallet_transactions
      where payment_order_id = new.id and kind = 'sale_credit'
    ) then
      insert into public.wallet_transactions(
        instructor_id, course_id, payment_order_id, kind,
        gross_amount, academy_rate, academy_amount, instructor_amount,
        currency, note
      ) values (
        v_course.instructor_id, new.course_id, new.id, 'sale_credit',
        new.amount, v_course.academy_commission_rate, v_academy, v_instructor,
        new.currency, 'إيراد دورة بعد اعتماد الدفع'
      );

      update public.instructor_wallets
      set pending_balance = pending_balance + v_instructor,
          total_earned = total_earned + v_instructor,
          updated_at = now()
      where instructor_id = v_course.instructor_id;
    end if;
  end if;
  return new;
end;
$function$;

CREATE OR REPLACE FUNCTION private.trg_notify_payment()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO ''
AS $function$
declare
  v_instr uuid;
  v_recipient uuid;
  v_notif_type text;
  v_notif_body text;
  v_ref_type text;
  v_ref_id uuid;
begin
  -- Determine recipient: for AI subscriptions use user_id; else student_id
  v_recipient := coalesce(new.student_id, new.user_id);

  if new.status = 'paid' and old.status is distinct from 'paid' then
    if new.order_type = 'ai_subscription' then
      v_notif_type := 'ai_sub_approved';
      v_notif_body := 'تم تأكيد دفعتك وتفعيل اشتراك الذكاء الاصطناعي — استمتع بالاستخدام!';
      v_ref_type := 'ai_subscription';
      v_ref_id := new.id;
    else
      v_notif_type := 'payment_approved';
      v_notif_body := 'تم تأكيد دفعتك وفتح الوصول للدورة';
      v_ref_type := 'course';
      v_ref_id := new.course_id;
    end if;

    if v_recipient is not null then
      perform public.create_notification(
        v_recipient,
        v_notif_type,
        v_notif_body,
        null,
        v_ref_type,
        v_ref_id
      );
    end if;

    -- Instructor notification only for course orders
    if new.order_type is distinct from 'ai_subscription' and new.course_id is not null then
      select instructor_id into v_instr from public.courses where id = new.course_id;
      if v_instr is not null then
        perform public.create_notification(
          v_instr,
          'sale_confirmed',
          'تم تأكيد دفعة جديدة لدورتك',
          null,
          'course',
          new.course_id
        );
      end if;
    end if;

  elsif new.status = 'rejected' and old.status is distinct from 'rejected' then
    if v_recipient is not null then
      perform public.create_notification(
        v_recipient,
        'payment_rejected',
        'تم رفض طلب الدفع الخاص بك',
        null,
        coalesce(new.order_type, 'course'),
        coalesce(new.course_id, new.id)
      );
    end if;
  end if;
  return new;
end;
$function$;
