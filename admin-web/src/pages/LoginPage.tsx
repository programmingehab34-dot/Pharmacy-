import { useState, type FormEvent } from 'react';
import { Navigate, useNavigate } from 'react-router-dom';
import {
  AlertCircle,
  BarChart3,
  Eye,
  EyeOff,
  Loader2,
  Lock,
  Package,
  ShoppingBag,
} from 'lucide-react';
import { useAuth } from '../auth/AuthProvider';
import { useToast } from '../components/Toast';
import { BrandLockup } from '../components/Brand';
import { FullScreenLoader } from '../components/FullScreenLoader';

const FEATURES = [
  {
    icon: ShoppingBag,
    title: 'تابع الطلبات',
    text: 'اطّلع على كل طلب وحدّث حالته حتى التسليم.',
  },
  {
    icon: Package,
    title: 'أدر المخزون',
    text: 'أضف المنتجات وعدّل الكميات والأسعار بسهولة.',
  },
  {
    icon: BarChart3,
    title: 'اعرف أرقامك',
    text: 'مبيعات اليوم والمنتجات منخفضة المخزون في لمحة.',
  },
];

export function LoginPage() {
  const { session, loading, signIn } = useAuth();
  const toast = useToast();
  const navigate = useNavigate();

  const [email, setEmail] = useState('');
  const [password, setPassword] = useState('');
  const [showPassword, setShowPassword] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const [busy, setBusy] = useState(false);

  if (loading) return <FullScreenLoader label="جارٍ التحقق من الجلسة…" />;
  if (session) return <Navigate to="/" replace />;

  const submit = async (event: FormEvent<HTMLFormElement>) => {
    event.preventDefault();
    setError(null);

    const cleanEmail = email.trim();
    if (!/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(cleanEmail)) {
      setError('أدخل بريداً إلكترونياً صالحاً.');
      return;
    }
    if (password.length < 6) {
      setError('كلمة المرور يجب أن تكون 6 أحرف على الأقل.');
      return;
    }

    setBusy(true);
    try {
      const profile = await signIn(cleanEmail, password);
      if (profile.role === 'admin') {
        toast.success('تم تسجيل الدخول بنجاح. أهلاً بك في لوحة التحكم.');
      } else {
        toast.error('تم تسجيل الدخول، لكن هذا الحساب لا يملك صلاحية الإدارة.');
      }
      navigate('/', { replace: true });
    } catch (signInError) {
      setError(
        signInError instanceof Error
          ? signInError.message
          : 'تعذّر تسجيل الدخول. أعد المحاولة.',
      );
    } finally {
      setBusy(false);
    }
  };

  return (
    <div className="login-page">
      <section className="login-brand-panel" aria-label="عن لوحة التحكم">
        <div className="login-brand-top">
          <BrandLockup light />
        </div>

        <div className="login-brand-copy">
          <span className="eyebrow light">لوحة الإدارة</span>
          <h1>
            كل ما تحتاجه لإدارة صيدليتك،
            <br />
            في مكان واحد.
          </h1>
          <p>
            واجهة عملية صُممت لصيدلية العلا لمتابعة الطلبات وإدارة المنتجات
            والمخزون، مع صورة واضحة عن أداء المتجر.
          </p>

          <ul className="login-features">
            {FEATURES.map((feature) => {
              const Icon = feature.icon;
              return (
                <li key={feature.title}>
                  <span className="feature-icon">
                    <Icon size={19} />
                  </span>
                  <span>
                    <strong>{feature.title}</strong>
                    <small>{feature.text}</small>
                  </span>
                </li>
              );
            })}
          </ul>
        </div>

        <div className="login-brand-footer">
          <span>صيدلية العلا · صنعاء</span>
          <span className="dot-separator" />
          <span>إدارة آمنة عبر Supabase</span>
        </div>

        <span className="login-blob blob-one" aria-hidden="true" />
        <span className="login-blob blob-two" aria-hidden="true" />
      </section>

      <section className="login-form-panel">
        <div className="login-form-card">
          <div className="login-mobile-brand">
            <BrandLockup compact />
          </div>

          <span className="eyebrow">مرحباً بعودتك</span>
          <h2>تسجيل الدخول</h2>
          <p className="muted login-subtitle">
            أدخل بيانات حساب المدير للمتابعة إلى لوحة التحكم.
          </p>

          {error ? (
            <div className="alert alert-danger" role="alert">
              <AlertCircle size={19} />
              <span>{error}</span>
            </div>
          ) : null}

          <form className="login-form" onSubmit={submit} noValidate>
            <label className="field">
              <span className="field-label">البريد الإلكتروني</span>
              <input
                className="input input-ltr"
                type="email"
                name="email"
                autoComplete="username"
                inputMode="email"
                dir="ltr"
                placeholder="name@example.com"
                value={email}
                onChange={(event) => setEmail(event.target.value)}
                disabled={busy}
                required
              />
            </label>

            <label className="field">
              <span className="field-label">كلمة المرور</span>
              <span className="input-with-action">
                <input
                  className="input input-ltr"
                  type={showPassword ? 'text' : 'password'}
                  name="password"
                  autoComplete="current-password"
                  dir="ltr"
                  placeholder="••••••••"
                  value={password}
                  onChange={(event) => setPassword(event.target.value)}
                  disabled={busy}
                  required
                />
                <button
                  type="button"
                  className="input-action"
                  onClick={() => setShowPassword((current) => !current)}
                  aria-label={
                    showPassword ? 'إخفاء كلمة المرور' : 'إظهار كلمة المرور'
                  }
                  tabIndex={-1}
                >
                  {showPassword ? <EyeOff size={18} /> : <Eye size={18} />}
                </button>
              </span>
            </label>

            <button
              type="submit"
              className="btn btn-primary btn-block btn-lg"
              disabled={busy}
            >
              {busy ? (
                <>
                  <Loader2 size={19} className="spin" />
                  جارٍ تسجيل الدخول…
                </>
              ) : (
                'تسجيل الدخول'
              )}
            </button>
          </form>

          <div className="login-note">
            <Lock size={15} />
            <span>
              لوحة مخصصة لإدارة الصيدلية. لا يوجد تسجيل حسابات جديدة من هنا.
            </span>
          </div>
        </div>

        <footer className="login-footer">
          © {new Date().getFullYear()} العلا فارما · جميع الحقوق محفوظة
        </footer>
      </section>
    </div>
  );
}
