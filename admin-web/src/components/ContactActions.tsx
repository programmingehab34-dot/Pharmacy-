import { Mail, Phone } from 'lucide-react';
import { normalizePhone } from '../lib/format';

export function ContactActions({
  email,
  phone,
}: {
  email?: string | null;
  phone?: string | null;
}) {
  if (!email && !phone) return null;

  return (
    <div className="contact-actions">
      {phone ? (
        <a className="btn btn-ghost btn-sm" href={`tel:${normalizePhone(phone)}`}>
          <Phone size={15} />
          {phone}
        </a>
      ) : null}
      {email ? (
        <a className="btn btn-ghost btn-sm" href={`mailto:${email}`}>
          <Mail size={15} />
          مراسلة
        </a>
      ) : null}
    </div>
  );
}
