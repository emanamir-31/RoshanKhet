import React from 'react';
import { TrendingUp, PieChart, Activity, Map, Sprout } from 'lucide-react';

const Analytics = () => {
  return (
    <div style={{ display: 'flex', flexDirection: 'column', gap: '1.5rem' }} className="animate-fade-in">
      <div>
        <h2 style={{ fontSize: '1.35rem', fontWeight: 800, color: '#1C2A24' }}>Platform Analytics & AI Intelligence</h2>
        <p style={{ fontSize: '0.85rem', color: '#65756E', marginTop: '0.2rem' }}>
          Real-time crop yield analytics, disease outbreak tracking, and farmer growth trends
        </p>
      </div>

      <div style={{ display: 'grid', gridTemplateColumns: 'repeat(auto-fit, minmax(320px, 1fr))', gap: '1.5rem' }}>
        {/* Analytics Card 1 */}
        <div className="admin-card">
          <h3 style={{ fontSize: '1.05rem', fontWeight: 800, color: '#1C2A24', marginBottom: '1rem' }}>
            Top Scanned Crop Diseases
          </h3>
          <div style={{ display: 'flex', flexDirection: 'column', gap: '0.85rem' }}>
            {[
              { name: 'Wheat Yellow Rust', count: '1,420 scans', severity: 'High' },
              { name: 'Cotton Leaf Curl Virus', count: '980 scans', severity: 'Medium' },
              { name: 'Rice Bacterial Leaf Blight', count: '650 scans', severity: 'Medium' },
              { name: 'Citrus Canker', count: '310 scans', severity: 'Low' },
            ].map((item, idx) => (
              <div key={idx} style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', padding: '0.65rem 0.85rem', background: '#F8FAF9', borderRadius: '10px' }}>
                <span style={{ fontWeight: 700, fontSize: '0.88rem', color: '#1C2A24' }}>{item.name}</span>
                <span style={{ fontSize: '0.8rem', fontWeight: 700, color: '#65756E' }}>{item.count}</span>
              </div>
            ))}
          </div>
        </div>

        {/* Analytics Card 2 */}
        <div className="admin-card">
          <h3 style={{ fontSize: '1.05rem', fontWeight: 800, color: '#1C2A24', marginBottom: '1rem' }}>
            Regional Active Farm Coverage
          </h3>
          <div style={{ display: 'flex', flexDirection: 'column', gap: '0.85rem' }}>
            {[
              { region: 'Multan District', farms: '3,850 Farms', share: '31%' },
              { region: 'Sialkot District', farms: '2,920 Farms', share: '24%' },
              { region: 'Faisalabad District', farms: '2,640 Farms', share: '21%' },
              { region: 'Bahawalpur District', farms: '1,890 Farms', share: '15%' },
            ].map((item, idx) => (
              <div key={idx} style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', padding: '0.65rem 0.85rem', background: '#F8FAF9', borderRadius: '10px' }}>
                <span style={{ fontWeight: 700, fontSize: '0.88rem', color: '#1C2A24' }}>{item.region}</span>
                <span style={{ fontSize: '0.8rem', fontWeight: 700, color: '#059669' }}>{item.share} ({item.farms})</span>
              </div>
            ))}
          </div>
        </div>
      </div>
    </div>
  );
};

export default Analytics;
