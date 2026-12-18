# Phase 06 — Pharmacy management workspace

## Implemented

The existing React workspace is preserved and made tenant-aware:

- dashboard, products, orders, consultations, prescriptions, support, customers, reports and settings all call APIs using the active `pharmacy_id`;
- API updates/deletes include `.eq('pharmacy_id', tenantId)` where direct table writes remain;
- product image and chat media uploads use `pharmacy/<id>/...` Storage paths;
- status changes use `set_order_status`, `set_consultation_status`, `review_prescription`, `set_support_ticket_status` and `reply_to_support_ticket`;
- inventory changes use the audited `adjust_inventory` RPC;
- store settings use `update_pharmacy_settings`;
- Realtime filters are scoped by `pharmacy_id` in `useAdminRealtime`.

`admin-web/src/lib/permissions.ts` mirrors the database's role defaults for UI gating only. RLS and RPCs remain the final authority.

## Preserved behavior

Order cancellation lock, order status history, chat text/image/audio flows, pagination, idempotency, read receipts, notifications and prescriptions were preserved; only tenant scoping and authoritative RPC calls were added.

## Build evidence

`npm run build --prefix admin-web` passed after the workspace refactor.
