import React, { useState } from 'react';
import { apiHostLabel } from '../api_config';
import {
  LayoutDashboard,
  Users,
  Sprout,
  Stethoscope,
  ShoppingBag,
  Package,
  TrendingUp,
  MessageSquare,
  Bell,
  ShieldAlert,
  ClipboardList,
  LogOut,
  ChevronRight,
  Search,
  Menu,
  X,
  Tractor,
  Server,
  Sliders,
} from 'lucide-react';

const navCategories = [
  {
    group: 'Main Console',
    items: [
      { id: 'dashboard', label: 'Dashboard', icon: LayoutDashboard },
    ],
  },
  {
    group: 'User Management',
    items: [
      { id: 'users', label: 'Users & Roles', icon: Users },
    ],
  },
  {
    group: 'Agricultural Operations',
    items: [
      { id: 'agriculture', label: 'Farms & Crops', icon: Sprout },
      { id: 'disease', label: 'AI Disease Detection', icon: Stethoscope },
    ],
  },
  {
    group: 'Commerce & Logistics',
    items: [
      { id: 'marketplace', label: 'Marketplace & Orders', icon: ShoppingBag },
      { id: 'inventory', label: 'Inventory & Stock', icon: Package },
    ],
  },
  {
    group: 'Market Intelligence',
    items: [
      { id: 'market-intelligence', label: 'Mandi Rates & Prices', icon: TrendingUp },
    ],
  },
  {
    group: 'Engagement & Comms',
    items: [
      { id: 'community', label: 'Community Forum', icon: MessageSquare },
      { id: 'communication', label: 'Notifications & Devices', icon: Bell },
    ],
  },
  {
    group: 'Governance & Security',
    items: [
      { id: 'moderation', label: 'Reports & Feedback', icon: ShieldAlert, badgeKey: 'open_reports' },
      { id: 'audit', label: 'Audit Logs', icon: ClipboardList },
      { id: 'settings', label: 'System Settings', icon: Sliders },
    ],
  },
];

const MainLayout = ({ activeTab, setActiveTab, user, onLogout, children }) => {
  const [sidebarOpen, setSidebarOpen] = useState(true);
  const [globalSearch, setGlobalSearch] = useState('');

  // Determine label for current breadcrumb
  const currentItem = navCategories
    .flatMap((c) => c.items)
    .find((item) => item.id === activeTab);

  return (
    <div style={{ display: 'flex', minHeight: '100vh', background: '#F8FAF9', color: '#1C2A24' }}>
      {/* Sidebar Overlay on mobile */}
      {!sidebarOpen && (
        <style>{`
          @media (max-width: 1024px) {
            .sidebar-wrapper { display: none !important; }
          }
        `}</style>
      )}

      {/* Sidebar Container */}
      <aside
        className="sidebar-wrapper"
        style={{
          width: '270px',
          background: '#1B3B2B',
          color: '#FFFFFF',
          display: 'flex',
          flexDirection: 'column',
          justifyContent: 'space-between',
          position: 'sticky',
          top: 0,
          height: '100vh',
          zIndex: 100,
          boxShadow: '4px 0 25px rgba(0,0,0,0.05)',
          transition: 'all 0.3s ease',
          flexShrink: 0,
        }}
      >
        <div>
          {/* Brand Header */}
          <div
            style={{
              padding: '1.5rem 1.5rem 1.25rem 1.5rem',
              display: 'flex',
              alignItems: 'center',
              justifyContent: 'space-between',
              borderBottom: '1px solid rgba(255,255,255,0.08)',
            }}
          >
            <div style={{ display: 'flex', alignItems: 'center', gap: '0.75rem' }}>
              <div
                style={{
                  width: '38px',
                  height: '38px',
                  borderRadius: '10px',
                  background: '#F8D568',
                  color: '#1B3B2B',
                  display: 'flex',
                  alignItems: 'center',
                  justifyContent: 'center',
                }}
              >
                <Tractor size={22} />
              </div>
              <div>
                <div style={{ fontSize: '1.2rem', fontWeight: 800, letterSpacing: '-0.02em', lineHeight: 1.1 }}>
                  Roshan Khet
                </div>
                <div style={{ fontSize: '0.72rem', color: '#A3C4B5', fontWeight: 600, marginTop: '2px' }}>
                  SuperAdmin Portal
                </div>
              </div>
            </div>

            <button
              onClick={() => setSidebarOpen(!sidebarOpen)}
              style={{
                background: 'transparent',
                border: 'none',
                color: '#A3C4B5',
                cursor: 'pointer',
                display: 'none',
              }}
              className="mobile-close-btn"
            >
              <X size={20} />
            </button>
          </div>

          {/* Navigation Links */}
          <div style={{ padding: '1rem 0.85rem', overflowY: 'auto', maxHeight: 'calc(100vh - 150px)' }}>
            {navCategories.map((group) => (
              <div key={group.group} style={{ marginBottom: '1.25rem' }}>
                <div
                  style={{
                    fontSize: '0.68rem',
                    fontWeight: 800,
                    color: '#659480',
                    textTransform: 'uppercase',
                    letterSpacing: '0.08em',
                    padding: '0 0.75rem 0.4rem 0.75rem',
                  }}
                >
                  {group.group}
                </div>
                {group.items.map((item) => {
                  const Icon = item.icon;
                  const isActive = activeTab === item.id;
                  return (
                    <button
                      key={item.id}
                      onClick={() => setActiveTab(item.id)}
                      style={{
                        width: '100%',
                        display: 'flex',
                        alignItems: 'center',
                        justifyContent: 'space-between',
                        padding: '0.65rem 0.75rem',
                        marginBottom: '0.25rem',
                        borderRadius: '10px',
                        border: 'none',
                        background: isActive ? '#254E3A' : 'transparent',
                        color: isActive ? '#FFFFFF' : '#D0E1D8',
                        fontWeight: isActive ? 700 : 500,
                        fontSize: '0.88rem',
                        cursor: 'pointer',
                        transition: 'all 0.15s ease',
                      }}
                    >
                      <div style={{ display: 'flex', alignItems: 'center', gap: '0.75rem' }}>
                        <Icon size={18} color={isActive ? '#F8D568' : '#A3C4B5'} />
                        <span>{item.label}</span>
                      </div>
                      {isActive && <ChevronRight size={14} color="#F8D568" />}
                    </button>
                  );
                })}
              </div>
            ))}
          </div>
        </div>

        {/* Sidebar Footer / User Info */}
        <div
          style={{
            padding: '1.25rem 1rem',
            borderTop: '1px solid rgba(255,255,255,0.08)',
            background: 'rgba(0,0,0,0.15)',
          }}
        >
          <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between' }}>
            <div style={{ display: 'flex', alignItems: 'center', gap: '0.65rem' }}>
              <div
                style={{
                  width: '36px',
                  height: '36px',
                  borderRadius: '50%',
                  background: '#F8D568',
                  color: '#1B3B2B',
                  fontWeight: 800,
                  fontSize: '0.9rem',
                  display: 'flex',
                  alignItems: 'center',
                  justifyContent: 'center',
                }}
              >
                {user?.full_name ? user.full_name.charAt(0) : 'A'}
              </div>
              <div style={{ overflow: 'hidden' }}>
                <div
                  style={{
                    fontSize: '0.85rem',
                    fontWeight: 700,
                    whiteSpace: 'nowrap',
                    textOverflow: 'ellipsis',
                    overflow: 'hidden',
                  }}
                >
                  {user?.full_name || 'Super Admin'}
                </div>
                <div style={{ fontSize: '0.72rem', color: '#A3C4B5' }}>{user?.email || 'admin@roshankhet.com'}</div>
              </div>
            </div>

            <button
              onClick={onLogout}
              title="Logout"
              style={{
                background: 'rgba(255,255,255,0.08)',
                border: 'none',
                borderRadius: '8px',
                width: '32px',
                height: '32px',
                display: 'flex',
                alignItems: 'center',
                justifyContent: 'center',
                color: '#FF9999',
                cursor: 'pointer',
              }}
            >
              <LogOut size={16} />
            </button>
          </div>
        </div>
      </aside>

      {/* Main Content Area */}
      <div style={{ flex: 1, display: 'flex', flexDirection: 'column', minWidth: 0 }}>
        {/* Top Header */}
        <header
          style={{
            height: '70px',
            background: '#FFFFFF',
            borderBottom: '1px solid #E6ECE8',
            padding: '0 2rem',
            display: 'flex',
            alignItems: 'center',
            justifyContent: 'space-between',
            position: 'sticky',
            top: 0,
            zIndex: 90,
          }}
        >
          {/* Left: Breadcrumbs & Toggle */}
          <div style={{ display: 'flex', alignItems: 'center', gap: '1rem' }}>
            <button
              onClick={() => setSidebarOpen(!sidebarOpen)}
              style={{
                background: 'transparent',
                border: 'none',
                color: '#65756E',
                cursor: 'pointer',
              }}
            >
              <Menu size={20} />
            </button>

            <div style={{ display: 'flex', alignItems: 'center', gap: '0.5rem', fontSize: '0.9rem' }}>
              <span style={{ color: '#889890', fontWeight: 600 }}>Roshan Khet Admin</span>
              <ChevronRight size={14} color="#C0C9C4" />
              <span style={{ fontWeight: 800, color: '#1C2A24' }}>
                {currentItem ? currentItem.label : 'Console'}
              </span>
            </div>
          </div>

          {/* Right: Quick Controls & System Status */}
          <div style={{ display: 'flex', alignItems: 'center', gap: '1.25rem' }}>
            {/* Live System Indicator */}
            <div
              style={{
                display: 'flex',
                alignItems: 'center',
                gap: '0.4rem',
                padding: '0.35rem 0.75rem',
                borderRadius: '99px',
                background: '#E6F4EA',
                color: '#137333',
                fontSize: '0.78rem',
                fontWeight: 700,
                border: '1px solid #CEEAD6',
              }}
            >
              <Server size={14} /> API: {apiHostLabel()}
            </div>

            {/* Profile Avatar */}
            <div
              onClick={() => setActiveTab('settings')}
              style={{
                display: 'flex',
                alignItems: 'center',
                gap: '0.6rem',
                cursor: 'pointer',
                padding: '0.35rem 0.6rem',
                borderRadius: '10px',
                border: '1px solid #E6ECE8',
                background: '#FAFBFB',
              }}
            >
              <div
                style={{
                  width: '32px',
                  height: '32px',
                  borderRadius: '50%',
                  background: '#1B3B2B',
                  color: '#FFFFFF',
                  fontSize: '0.82rem',
                  fontWeight: 700,
                  display: 'flex',
                  alignItems: 'center',
                  justifyContent: 'center',
                }}
              >
                {user?.full_name ? user.full_name.charAt(0) : 'A'}
              </div>
              <span style={{ fontSize: '0.85rem', fontWeight: 700, color: '#1C2A24' }}>
                {user?.full_name || 'Super Admin'}
              </span>
            </div>
          </div>
        </header>

        {/* Page Container */}
        <main style={{ flex: 1, padding: '2rem', overflowY: 'auto' }}>{children}</main>
      </div>
    </div>
  );
};

export default MainLayout;
