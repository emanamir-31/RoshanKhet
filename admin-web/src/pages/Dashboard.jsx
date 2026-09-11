import React, { useState, useEffect } from 'react';
import {
  Users,
  Sprout,
  Stethoscope,
  ShoppingBag,
  TrendingUp,
  ShieldAlert,
  CheckCircle2,
  DollarSign,
  AlertCircle,
  Clock,
  ArrowUpRight,
} from 'lucide-react';
import StatCard from '../components/StatCard';
import StatusBadge from '../components/StatusBadge';
import { dashboardApi } from '../api';

const Dashboard = ({ onNavigate }) => {
  const [data, setData] = useState(null);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState('');

  const fetchOverview = async () => {
    setLoading(true);
    setError('');
    try {
      const res = await dashboardApi.getOverview();
      setData(res);
    } catch (err) {
      console.error('Error fetching dashboard overview:', err);
      setError('Failed to load dashboard metrics from backend.');
    } finally {
      setLoading(false);
    }
  };

  useEffect(() => {
    fetchOverview();
  }, []);

  if (loading) {
    return (
      <div style={{ padding: '2rem 0', textAlign: 'center', color: '#65756E' }}>
        <div className="spinner" style={{ margin: '0 auto 1rem auto' }} />
        <p style={{ fontWeight: 600 }}>Fetching live platform analytics...</p>
      </div>
    );
  }

  return (
    <div style={{ display: 'flex', flexDirection: 'column', gap: '2rem' }}>
      {/* Welcome & Banner */}
      <div
        style={{
          background: 'linear-gradient(135deg, #1B3B2B 0%, #2A5A43 100%)',
          borderRadius: '20px',
          padding: '2rem 2.5rem',
          color: '#FFFFFF',
          boxShadow: '0 10px 30px rgba(27, 59, 43, 0.15)',
          display: 'flex',
          justifyContent: 'space-between',
          alignItems: 'center',
          flexWrap: 'wrap',
          gap: '1.5rem',
        }}
      >
        <div>
          <div
            style={{
              display: 'inline-flex',
              alignItems: 'center',
              gap: '0.4rem',
              background: 'rgba(248, 213, 104, 0.2)',
              color: '#F8D568',
              padding: '0.3rem 0.75rem',
              borderRadius: '99px',
              fontSize: '0.78rem',
              fontWeight: 700,
              marginBottom: '0.75rem',
            }}
          >
            <CheckCircle2 size={14} /> Roshan Khet SuperAdmin Platform
          </div>
          <h1 style={{ fontSize: '2.2rem', fontWeight: 800, margin: '0 0 0.5rem 0', letterSpacing: '-0.02em' }}>
            System Overview & Operations
          </h1>
          <p style={{ margin: 0, color: '#D0E1D8', fontSize: '0.95rem', maxWidth: '650px', lineHeight: 1.5 }}>
            Real-time management dashboard monitoring farmers, crops, AI disease scans, marketplace listings, orders, and moderation queues.
          </p>
        </div>

        <div style={{ display: 'flex', gap: '0.75rem', flexWrap: 'wrap' }}>
          <button
            onClick={() => onNavigate && onNavigate('moderation')}
            style={{
              background: '#F8D568',
              color: '#1B3B2B',
              fontWeight: 800,
              padding: '0.75rem 1.25rem',
              borderRadius: '12px',
              border: 'none',
              cursor: 'pointer',
              fontSize: '0.88rem',
              display: 'flex',
              alignItems: 'center',
              gap: '0.5rem',
            }}
          >
            <ShieldAlert size={18} /> Moderation Queue ({data?.open_reports || 0})
          </button>
        </div>
      </div>

      {error && (
        <div style={{ background: '#FEE2E2', color: '#B91C1C', padding: '1rem', borderRadius: '12px', fontWeight: 600 }}>
          {error}
        </div>
      )}

      {/* KPI Grid */}
      <div style={{ display: 'grid', gridTemplateColumns: 'repeat(auto-fit, minmax(240px, 1fr))', gap: '1.25rem' }}>
        <StatCard
          title="Total Registered Users"
          value={data?.total_users || 0}
          subtitle={`${data?.total_farmers || 0} Farmers • ${data?.total_buyers || 0} Buyers`}
          icon={Users}
          color="#1B3B2B"
        />
        <StatCard
          title="Active Farms & Crops"
          value={data?.active_crops || 0}
          subtitle={`Across ${data?.total_farms || 0} registered farms`}
          icon={Sprout}
          color="#2E7D32"
        />
        <StatCard
          title="AI Disease Scans"
          value={data?.total_diagnoses || 0}
          subtitle={`${data?.accepted_diagnoses || 0} Valid • ${data?.rejected_diagnoses || 0} Invalid`}
          icon={Stethoscope}
          color="#1565C0"
        />
        <StatCard
          title="Marketplace Listings"
          value={data?.total_listings || 0}
          subtitle={`${data?.pending_listings || 0} Pending Approval`}
          icon={ShoppingBag}
          color="#D97706"
        />
        <StatCard
          title="Total Orders Placed"
          value={data?.total_orders || 0}
          subtitle={`${data?.delivered_orders || 0} Delivered`}
          icon={TrendingUp}
          color="#7B1FA2"
        />
        <StatCard
          title="Open Reports / Moderation"
          value={data?.open_reports || 0}
          subtitle={`${data?.resolved_reports || 0} Reports Resolved`}
          icon={ShieldAlert}
          color="#C5221F"
        />
      </div>

      {/* Section Grid: Distribution & Breakdown */}
      <div style={{ display: 'grid', gridTemplateColumns: 'repeat(auto-fit, minmax(380px, 1fr))', gap: '1.5rem' }}>
        {/* AI Disease Detection Breakdown */}
        <div
          style={{
            background: '#FFFFFF',
            borderRadius: '16px',
            padding: '1.5rem',
            border: '1px solid #E6ECE8',
            boxShadow: '0 4px 20px rgba(0,0,0,0.02)',
          }}
        >
          <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', marginBottom: '1.25rem' }}>
            <h3 style={{ fontSize: '1.1rem', fontWeight: 800, color: '#1C2A24', margin: 0 }}>
              AI Disease Detections
            </h3>
            <span style={{ fontSize: '0.8rem', color: '#65756E', fontWeight: 600 }}>By Disease Type</span>
          </div>

          {!data?.disease_distribution || data.disease_distribution.length === 0 ? (
            <div style={{ color: '#889890', fontSize: '0.88rem', padding: '1rem 0' }}>No disease scans recorded yet.</div>
          ) : (
            <div style={{ display: 'flex', flexDirection: 'column', gap: '0.85rem' }}>
              {data.disease_distribution.slice(0, 5).map((item, idx) => (
                <div key={idx} style={{ display: 'flex', flexDirection: 'column', gap: '0.3rem' }}>
                  <div style={{ display: 'flex', justifyContent: 'space-between', fontSize: '0.85rem', fontWeight: 700 }}>
                    <span>{item.predicted_disease || 'Unknown Disease'}</span>
                    <span style={{ color: '#1565C0' }}>{item.count} scans</span>
                  </div>
                  <div style={{ height: '8px', background: '#F1F3F4', borderRadius: '4px', overflow: 'hidden' }}>
                    <div
                      style={{
                        width: `${Math.min(100, (item.count / (data.accepted_diagnoses || 1)) * 100)}%`,
                        height: '100%',
                        background: '#1565C0',
                        borderRadius: '4px',
                      }}
                    />
                  </div>
                </div>
              ))}
            </div>
          )}
        </div>

        {/* Marketplace Listings Status */}
        <div
          style={{
            background: '#FFFFFF',
            borderRadius: '16px',
            padding: '1.5rem',
            border: '1px solid #E6ECE8',
            boxShadow: '0 4px 20px rgba(0,0,0,0.02)',
          }}
        >
          <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', marginBottom: '1.25rem' }}>
            <h3 style={{ fontSize: '1.1rem', fontWeight: 800, color: '#1C2A24', margin: 0 }}>
              Marketplace Activity
            </h3>
            <span style={{ fontSize: '0.8rem', color: '#65756E', fontWeight: 600 }}>Listings Breakdown</span>
          </div>

          <div style={{ display: 'grid', gridTemplateColumns: '1fr 1fr', gap: '1rem' }}>
            <div style={{ background: '#F8FAF9', padding: '1rem', borderRadius: '12px', border: '1px solid #E6ECE8' }}>
              <div style={{ fontSize: '0.78rem', color: '#65756E', fontWeight: 700 }}>Active Listings</div>
              <div style={{ fontSize: '1.5rem', fontWeight: 800, color: '#137333', marginTop: '0.2rem' }}>
                {data?.active_listings || 0}
              </div>
            </div>

            <div style={{ background: '#FEF7E0', padding: '1rem', borderRadius: '12px', border: '1px solid #FEEFC3' }}>
              <div style={{ fontSize: '0.78rem', color: '#B06000', fontWeight: 700 }}>Pending Approval</div>
              <div style={{ fontSize: '1.5rem', fontWeight: 800, color: '#B06000', marginTop: '0.2rem' }}>
                {data?.pending_listings || 0}
              </div>
            </div>

            <div style={{ background: '#F8FAF9', padding: '1rem', borderRadius: '12px', border: '1px solid #E6ECE8' }}>
              <div style={{ fontSize: '0.78rem', color: '#65756E', fontWeight: 700 }}>Sold Out</div>
              <div style={{ fontSize: '1.5rem', fontWeight: 800, color: '#1A73E8', marginTop: '0.2rem' }}>
                {data?.sold_listings || 0}
              </div>
            </div>

            <div style={{ background: '#F8FAF9', padding: '1rem', borderRadius: '12px', border: '1px solid #E6ECE8' }}>
              <div style={{ fontSize: '0.78rem', color: '#65756E', fontWeight: 700 }}>Delivered Orders</div>
              <div style={{ fontSize: '1.5rem', fontWeight: 800, color: '#137333', marginTop: '0.2rem' }}>
                {data?.delivered_orders || 0}
              </div>
            </div>
          </div>
        </div>
      </div>
    </div>
  );
};

export default Dashboard;
