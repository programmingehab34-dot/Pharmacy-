/**
 * The active pharmacy is selected by AuthProvider from the signed-in
 * user's memberships. Every pharmacy-scoped API call reads this value;
 * Supabase RLS remains the final authority on the server.
 */
let activePharmacyId: number | null = null;

export function setActivePharmacyId(id: number | null): void {
  activePharmacyId = typeof id === 'number' && id > 0 ? id : null;
}

export function getActivePharmacyId(): number | null {
  return activePharmacyId;
}

export function requireActivePharmacyId(): number {
  if (!activePharmacyId) {
    throw new Error('لم يتم اختيار صيدلية نشطة لهذا الحساب.');
  }
  return activePharmacyId;
}
