import { HashRouter, Navigate, Route, Routes } from 'react-router-dom';
import { QueryClient, QueryClientProvider } from '@tanstack/react-query';
import { AuthProvider } from './auth/AuthProvider';
import { PharmacyRoute, PlatformRoute } from './auth/ProtectedRoute';
import { ToastProvider } from './components/Toast';
import { AppLayout } from './components/AppLayout';
import { PlatformLayout } from './components/PlatformLayout';
import { LoginPage } from './pages/LoginPage';
import { DashboardPage } from './pages/DashboardPage';
import { ProductsPage } from './pages/ProductsPage';
import { OrdersPage } from './pages/OrdersPage';
import { ConsultationsPage } from './pages/ConsultationsPage';
import { PrescriptionsPage } from './pages/PrescriptionsPage';
import { SupportPage } from './pages/SupportPage';
import { CustomersPage } from './pages/CustomersPage';
import { ReportsPage } from './pages/ReportsPage';
import { SettingsPage } from './pages/SettingsPage';
import { NotFoundPage } from './pages/NotFoundPage';
import { PlatformDashboardPage } from './pages/PlatformDashboardPage';
import { PlatformPharmaciesPage } from './pages/PlatformPharmaciesPage';
import { PlatformUsersPage } from './pages/PlatformUsersPage';
import { PlatformTaxonomyPage } from './pages/PlatformTaxonomyPage';
import { PlatformAuditPage } from './pages/PlatformAuditPage';
import { PlatformSettingsPage } from './pages/PlatformSettingsPage';

const queryClient = new QueryClient({
  defaultOptions: {
    queries: {
      staleTime: 20_000,
      retry: 1,
      refetchOnWindowFocus: true,
    },
  },
});

export default function App() {
  return (
    <QueryClientProvider client={queryClient}>
      <ToastProvider>
        <AuthProvider>
          <HashRouter>
            <Routes>
              <Route path="/login" element={<LoginPage />} />

              <Route element={<PharmacyRoute />}>
                <Route element={<AppLayout />}>
                  <Route index element={<DashboardPage />} />
                  <Route path="orders" element={<OrdersPage />} />
                  <Route path="products" element={<ProductsPage />} />
                  <Route
                    path="consultations"
                    element={<ConsultationsPage />}
                  />
                  <Route
                    path="prescriptions"
                    element={<PrescriptionsPage />}
                  />
                  <Route path="support" element={<SupportPage />} />
                  <Route path="customers" element={<CustomersPage />} />
                  <Route path="reports" element={<ReportsPage />} />
                  <Route path="settings" element={<SettingsPage />} />
                </Route>
              </Route>

              <Route element={<PlatformRoute />}>
                <Route element={<PlatformLayout />}>
                  <Route path="platform" element={<PlatformDashboardPage />} />
                  <Route
                    path="platform/pharmacies"
                    element={<PlatformPharmaciesPage />}
                  />
                  <Route path="platform/users" element={<PlatformUsersPage />} />
                  <Route
                    path="platform/taxonomy"
                    element={<PlatformTaxonomyPage />}
                  />
                  <Route path="platform/audit" element={<PlatformAuditPage />} />
                  <Route
                    path="platform/settings"
                    element={<PlatformSettingsPage />}
                  />
                </Route>
              </Route>

              <Route path="/404" element={<NotFoundPage />} />
              <Route path="*" element={<Navigate to="/404" replace />} />
            </Routes>
          </HashRouter>
        </AuthProvider>
      </ToastProvider>
    </QueryClientProvider>
  );
}
