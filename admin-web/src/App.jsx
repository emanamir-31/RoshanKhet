import React, { useState, useEffect } from 'react';
import MainLayout from './components/MainLayout';
import Login from './pages/Login';
import Dashboard from './pages/Dashboard';
import Users from './pages/Users';
import FarmsCrops from './pages/FarmsCrops';
import DiseaseDetection from './pages/DiseaseDetection';
import Marketplace from './pages/Marketplace';
import InventoryPage from './pages/InventoryPage';
import MarketPricesPage from './pages/MarketPricesPage';
import CommunityPage from './pages/CommunityPage';
import CommunicationPage from './pages/CommunicationPage';
import ModerationPage from './pages/ModerationPage';
import AuditLogsPage from './pages/AuditLogsPage';
import Settings from './pages/Settings';
import { authApi } from './api';
import { auth, onAuthStateChanged } from './firebase';

function App() {
  const [user, setUser] = useState(null);
  const [authReady, setAuthReady] = useState(false);
  const [activeTab, setActiveTab] = useState('dashboard');

  useEffect(() => {
    let active = true;
    let validation = 0;
    const unsubscribe = onAuthStateChanged(auth, async (firebaseUser) => {
      const currentValidation = ++validation;
      setAuthReady(false);
      if (!firebaseUser) {
        setUser(null);
        localStorage.removeItem('firebase_token');
        localStorage.removeItem('admin_user');
        if (active && currentValidation === validation) setAuthReady(true);
        return;
      }

      try {
        const token = await firebaseUser.getIdToken();
        if (!active || currentValidation !== validation) return;
        localStorage.setItem('firebase_token', token);
        const data = await authApi.getMe();
        if (!active || currentValidation !== validation) return;
        if (data && (data.role === 'ADMIN' || data.role === 'SUPER_ADMIN' || data.is_staff || data.is_superuser)) {
          setUser(data);
          localStorage.setItem('admin_user', JSON.stringify(data));
        } else {
          setUser(null);
          localStorage.removeItem('admin_user');
        }
      } catch {
        if (!active || currentValidation !== validation) return;
        setUser(null);
        localStorage.removeItem('firebase_token');
        localStorage.removeItem('admin_user');
      } finally {
        if (active && currentValidation === validation) setAuthReady(true);
      }
    });

    return () => {
      active = false;
      unsubscribe();
    };
  }, []);

  const handleLoginSuccess = (userData) => {
    setUser(userData);
    localStorage.setItem('admin_user', JSON.stringify(userData));
  };

  const handleLogout = async () => {
    try {
      await authApi.logout();
    } catch (e) {
      console.error(e);
    }
    setUser(null);
    localStorage.removeItem('admin_user');
    localStorage.removeItem('firebase_token');
  };

  if (!authReady) {
    return <div role="status" aria-busy="true">Checking authentication…</div>;
  }

  if (!user) {
    return <Login onLoginSuccess={handleLoginSuccess} />;
  }

  return (
    <MainLayout activeTab={activeTab} setActiveTab={setActiveTab} user={user} onLogout={handleLogout}>
      {activeTab === 'dashboard' && <Dashboard onNavigate={(tab) => setActiveTab(tab)} />}
      {activeTab === 'users' && <Users />}
      {activeTab === 'agriculture' && <FarmsCrops />}
      {activeTab === 'disease' && <DiseaseDetection />}
      {activeTab === 'marketplace' && <Marketplace />}
      {activeTab === 'inventory' && <InventoryPage />}
      {activeTab === 'market-intelligence' && <MarketPricesPage />}
      {activeTab === 'community' && <CommunityPage />}
      {activeTab === 'communication' && <CommunicationPage />}
      {activeTab === 'moderation' && <ModerationPage />}
      {activeTab === 'audit' && <AuditLogsPage />}
      {activeTab === 'settings' && <Settings user={user} onUpdateUser={handleLoginSuccess} />}
    </MainLayout>
  );
}

export default App;
