/** Normalize Somali phone numbers to `252` + local digits (matches Flutter app). */
export const normalizePhone = (phone: string): string => {
  const digits = phone.trim().replace(/\s+/g, '').replace(/\D/g, '');
  if (!digits) {
    return '';
  }
  if (digits.startsWith('252')) {
    return digits;
  }
  if (digits.startsWith('0')) {
    return `252${digits.slice(1)}`;
  }
  return `252${digits}`;
};

/** Legacy and normalized formats for database lookups. */
export const phoneLookupVariants = (phone: string): string[] => {
  const normalized = normalizePhone(phone);
  if (!normalized) {
    return [];
  }

  const local = normalized.slice(3);
  return [...new Set([normalized, local, `0${local}`])];
};
