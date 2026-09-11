import React, { useState } from 'react';
import { CloudSun, AlertTriangle, Send, CheckCircle2 } from 'lucide-react';

const WeatherAlerts = () => {
  const [alertSent, setAlertSent] = useState(false);
  const [district, setDistrict] = useState('Multan');
  const [alertText, setAlertText] = useState('Heavy monsoon rain advisory for southern Punjab. Ensure proper field drainage for standing cotton crops.');

  const handleBroadcast = (e) => {
    e.preventDefault();
    setAlertSent(true);
    setTimeout(() => setAlertSent(false), 4000);
  };

  return (
    <div style={{ display: 'flex', flexDirection: 'column', gap: '1.5rem' }} className="animate-fade-in">
      <div>
        <h2 style={{ fontSize: '1.35rem', fontWeight: 800, color: '#1C2A24' }}>Weather Advisories & Alerts</h2>
        <p style={{ fontSize: '0.85rem', color: '#65756E', marginTop: '0.2rem' }}>
          Broadcast extreme weather warnings directly to farmers in affected districts
        </p>
      </div>

      {alertSent && (
        <div style={{ background: '#D1FAE5', color: '#065F46', padding: '0.85rem 1.25rem', borderRadius: '12px', fontWeight: 700, display: 'flex', alignItems: 'center', gap: '0.5rem' }}>
          <CheckCircle2 size={20} /> Weather alert broadcasted to {district} farmers successfully!
        </div>
      )}

      <div style={{ display: 'grid', gridTemplateColumns: '1fr 340px', gap: '1.5rem' }}>
        {/* Broadcast Form */}
        <div className="admin-card" style={{ display: 'flex', flexDirection: 'column', gap: '1.25rem' }}>
          <h3 style={{ fontSize: '1.1rem', fontWeight: 800, color: '#1C2A24' }}>Issue Weather Warning</h3>
          
          <form onSubmit={handleBroadcast} style={{ display: 'flex', flexDirection: 'column', gap: '1rem' }}>
            <div>
              <label style={{ display: 'block', fontSize: '0.82rem', fontWeight: 700, marginBottom: '0.35rem' }}>Target District</label>
              <select
                value={district}
                onChange={(e) => setDistrict(e.target.value)}
                style={{ width: '100%', padding: '0.65rem', borderRadius: '10px', border: '1px solid #E6ECE8', outline: 'none' }}
              >
                <option value="Multan">Multan District</option>
                <option value="Sialkot">Sialkot District</option>
                <option value="Sargodha">Sargodha District</option>
                <option value="Faisalabad">Faisalabad District</option>
                <option value="All Punjab">All Punjab Districts</option>
              </select>
            </div>

            <div>
              <label style={{ display: 'block', fontSize: '0.82rem', fontWeight: 700, marginBottom: '0.35rem' }}>Advisory Message</label>
              <textarea
                rows={4}
                value={alertText}
                onChange={(e) => setAlertText(e.target.value)}
                style={{ width: '100%', padding: '0.65rem', borderRadius: '10px', border: '1px solid #E6ECE8', outline: 'none', resize: 'vertical' }}
              />
            </div>

            <button type="submit" className="btn-primary" style={{ alignSelf: 'flex-start' }}>
              <Send size={16} /> Broadcast Advisory to Farmers
            </button>
          </form>
        </div>

        {/* Active Weather Status */}
        <div className="admin-card" style={{ display: 'flex', flexDirection: 'column', gap: '1rem' }}>
          <h4 style={{ fontSize: '1.05rem', fontWeight: 800, color: '#1C2A24' }}>Active Regional Weather</h4>
          <div style={{ display: 'flex', flexDirection: 'column', gap: '0.75rem' }}>
            <div style={{ background: '#F8FAF9', padding: '0.85rem', borderRadius: '10px', display: 'flex', justifyContent: 'space-between', alignItems: 'center' }}>
              <div>
                <div style={{ fontWeight: 800, color: '#1C2A24' }}>Multan</div>
                <div style={{ fontSize: '0.78rem', color: '#65756E' }}>34°C • Humid</div>
              </div>
              <span className="badge badge-warning">Rain Warning</span>
            </div>
            <div style={{ background: '#F8FAF9', padding: '0.85rem', borderRadius: '10px', display: 'flex', justifyContent: 'space-between', alignItems: 'center' }}>
              <div>
                <div style={{ fontWeight: 800, color: '#1C2A24' }}>Sialkot</div>
                <div style={{ fontSize: '0.78rem', color: '#65756E' }}>29°C • Clear</div>
              </div>
              <span className="badge badge-success">Normal</span>
            </div>
          </div>
        </div>
      </div>
    </div>
  );
};

export default WeatherAlerts;
