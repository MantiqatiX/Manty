import React from 'react';
import { Home, MessageCircle, ShoppingBag, UserRound } from 'lucide-react';
import { useApp } from '../context/AppContext';
import { canAccessMerchantDashboard, canAccessProfessionalDashboard } from '../utils/dashboardAccess';

/**
 * Small-screen navigation adapted from the R7 mobile experience.
 * It intentionally exposes only routes and actions supported by the current
 * Manty AppContext; legacy MantyGo, wallet, sponsored-feed and admin actions
 * are not wired here.
 */
export const MobileBottomNav: React.FC = () => {
  const {
    currentView,
    setCurrentView,
    cartItems,
    setIsCartOpen,
    isCartOpen,
    authSession,
    currentBusiness,
    authLoading,
    setIsLoginModalOpen,
  } = useApp();

  const cartCount = cartItems.reduce((total, item) => total + item.quantity, 0);
  const isAccountActive = currentView === 'account_portal'
    || currentView === 'merchant_admin'
    || currentView === 'super_admin'
    || currentView === 'professional_dashboard';

  const openAccount = () => {
    if (authLoading) return;
    if (!authSession.isAuthenticated) {
      setIsLoginModalOpen(true);
      return;
    }
    if (authSession.role === 'admin') {
      setCurrentView('super_admin');
      return;
    }
    if (canAccessMerchantDashboard(authSession) && currentBusiness) {
      setCurrentView('merchant_admin');
      return;
    }
    if (canAccessProfessionalDashboard(authSession)) {
      setCurrentView('professional_dashboard');
      return;
    }
    setCurrentView('account_portal');
  };

  const itemClass = (active: boolean) =>
    `flex min-h-14 flex-col items-center justify-center gap-1 rounded-xl px-2 py-1 text-[10px] font-bold transition-colors focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-amber-400 focus-visible:ring-offset-2 focus-visible:ring-offset-slate-950 ${
      active ? 'bg-amber-400/15 text-amber-300' : 'text-slate-300 hover:bg-white/10 hover:text-white'
    }`;

  return (
    <nav
      aria-label="التنقل الرئيسي للهاتف"
      data-testid="mobile-bottom-nav"
      dir="rtl"
      className="fixed inset-x-0 bottom-0 z-40 border-t border-slate-700 bg-slate-950/95 px-2 pt-1.5 pb-[max(0.375rem,env(safe-area-inset-bottom))] shadow-[0_-8px_24px_rgba(15,23,42,0.16)] backdrop-blur-xl md:hidden"
    >
      <div className="mx-auto grid max-w-lg grid-cols-4 gap-1">
        <button
          type="button"
          data-testid="mobile-nav-directory"
          aria-current={currentView === 'directory' ? 'page' : undefined}
          onClick={() => setCurrentView('directory')}
          className={itemClass(currentView === 'directory')}
        >
          <Home aria-hidden="true" className="h-5 w-5" />
          <span>الدليل</span>
        </button>

        <button
          type="button"
          data-testid="mobile-nav-cart"
          onClick={() => setIsCartOpen(true)}
          className={itemClass(isCartOpen)}
          aria-current={isCartOpen ? 'true' : undefined}
          aria-label={`فتح السلة، عدد المنتجات ${cartCount}`}
        >
          <span className="relative">
            <ShoppingBag aria-hidden="true" className="h-5 w-5" />
            {cartCount > 0 && (
              <span className="absolute -right-2 -top-2 flex h-4 min-w-4 items-center justify-center rounded-full border border-slate-950 bg-amber-400 px-1 text-[9px] font-black text-slate-950">
                {cartCount > 99 ? '99+' : cartCount}
              </span>
            )}
          </span>
          <span>السلة</span>
        </button>

        <button
          type="button"
          data-testid="mobile-nav-contact"
          aria-current={currentView === 'contact_us' ? 'page' : undefined}
          onClick={() => setCurrentView('contact_us')}
          className={itemClass(currentView === 'contact_us')}
        >
          <MessageCircle aria-hidden="true" className="h-5 w-5" />
          <span>تواصل</span>
        </button>

        <button
          type="button"
          data-testid="mobile-nav-account"
          onClick={openAccount}
          disabled={authLoading}
          aria-current={isAccountActive ? 'page' : undefined}
          className={`${itemClass(isAccountActive)} disabled:cursor-wait disabled:opacity-60`}
        >
          <UserRound aria-hidden="true" className="h-5 w-5" />
          <span>{authLoading ? 'تحقق…' : authSession.isAuthenticated ? 'حسابي' : 'دخول'}</span>
        </button>
      </div>
    </nav>
  );
};
