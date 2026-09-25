import React from 'react';
import { Sprout, AlertTriangle, CheckCircle2, Shield } from 'lucide-react';

const Crops = () => {
  const cropsList = [
    { id: 'CRP-01', farmer: 'Zahid Iqbal', crop: 'Super Basmati Rice', area: '12 Acres', location: 'Multan', status: 'Healthy', progress: '75%' },
    { id: 'CRP-02', farmer: 'Mariam Bibi', crop: 'Faisalabad-08 Wheat', area: '25 Acres', location: 'Sialkot', status: 'Scan Recommended', progress: '40%' },
    { id: 'CRP-03', farmer: 'Arif Hussain', crop: 'Chaunsa Mango Orchard', area: '18 Acres', location: 'Lahore', status: 'Healthy', progress: '90%' },
    { id: 'CRP-04', farmer: 'Rashid Minhas', crop: 'FH-142 Cotton', area: '30 Acres', location: 'Bahawalpur', status: 'Infected (Leaf Curl)', progress: '55%' },
  ];

  return (
    <div style={{ display: 'flex', flexDirection: 'column', gap: '1.5rem' }} className="animate-fade-in">
      <div>
        <h2 style={{ fontSize: '1.35rem', fontWeight: 800, color: '#1C2A24' }}>Crop Health & AI Disease Scans</h2>
        <p style={{ fontSize: '0.85rem', color: '#65756E', marginTop: '0.2rem' }}>
          Monitor active farm acreage, crop growth stages, and AI diagnostic results
        </p>
      </div>

      <div className="admin-card" style={{ padding: 0, overflow: 'hidden' }}>
        <table className="custom-table">
          <thead>
            <tr>
              <th>Crop ID</th>
              <th>Farmer Name</th>
              <th>Crop Variant</th>
              <th>Acreage</th>
              <th>Location</th>
              <th>Health Status</th>
            </tr>
          </thead>
          <tbody>
            {cropsList.map((c) => (
              <tr key={c.id}>
                <td style={{ fontWeight: 700, color: '#65756E' }}>{c.id}</td>
                <td style={{ fontWeight: 800, color: '#1C2A24' }}>{c.farmer}</td>
                <td style={{ fontWeight: 700 }}>{c.crop}</td>
                <td>{c.area}</td>
                <td>{c.location}, PK</td>
                <td>
                  <span className={`badge ${c.status === 'Healthy' ? 'badge-success' : c.status.includes('Infected') ? 'badge-danger' : 'badge-warning'}`}>
                    {c.status}
                  </span>
                </td>
              </tr>
            ))}
          </tbody>
        </table>
      </div>
    </div>
  );
};

export default Crops;
