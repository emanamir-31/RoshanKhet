import React from 'react';
import { Wallet, TrendingUp, CreditCard, ArrowUpRight, CheckCircle2 } from 'lucide-react';

const Financials = () => {
  const transactions = [
    { id: 'TXN-8821', user: 'Zahid Iqbal', amount: 'Rs 85,000', type: 'Payout', status: 'SUCCESS', date: '2026-09-02' },
    { id: 'TXN-8822', user: 'Tariq Mehmood', amount: 'Rs 142,000', type: 'Escrow Lock', status: 'SUCCESS', date: '2026-09-02' },
    { id: 'TXN-8823', user: 'Mariam Bibi', amount: 'Rs 12,500', type: 'Purchase', status: 'SUCCESS', date: '2026-09-01' },
    { id: 'TXN-8824', user: 'Arif Hussain', amount: 'Rs 45,000', type: 'Deposit', status: 'PENDING', date: '2026-09-03' },
  ];

  return (
    <div style={{ display: 'flex', flexDirection: 'column', gap: '1.5rem' }} className="animate-fade-in">
      <div>
        <h2 style={{ fontSize: '1.35rem', fontWeight: 800, color: '#1C2A24' }}>Financial Overview & Escrow</h2>
        <p style={{ fontSize: '0.85rem', color: '#65756E', marginTop: '0.2rem' }}>
          Track platform gross transaction volume, payment escrow, and payouts
        </p>
      </div>

      <div style={{ display: 'grid', gridTemplateColumns: 'repeat(auto-fit, minmax(240px, 1fr))', gap: '1.25rem' }}>
        <div className="admin-card">
          <div style={{ fontSize: '0.82rem', color: '#65756E', fontWeight: 600 }}>Total Volume Processed</div>
          <div style={{ fontSize: '1.8rem', fontWeight: 800, color: '#1C2A24', marginTop: '0.3rem' }}>Rs 18.4M</div>
        </div>
        <div className="admin-card">
          <div style={{ fontSize: '0.82rem', color: '#65756E', fontWeight: 600 }}>Escrow Balance Held</div>
          <div style={{ fontSize: '1.8rem', fontWeight: 800, color: '#059669', marginTop: '0.3rem' }}>Rs 3.2M</div>
        </div>
        <div className="admin-card">
          <div style={{ fontSize: '0.82rem', color: '#65756E', fontWeight: 600 }}>Platform Commission (2.5%)</div>
          <div style={{ fontSize: '1.8rem', fontWeight: 800, color: '#D97706', marginTop: '0.3rem' }}>Rs 460,000</div>
        </div>
      </div>

      {/* Transaction Table */}
      <div className="admin-card" style={{ padding: 0, overflow: 'hidden' }}>
        <div style={{ padding: '1.25rem 1.5rem', borderBottom: '1px solid #E6ECE8' }}>
          <h3 style={{ fontSize: '1.1rem', fontWeight: 800, color: '#1C2A24' }}>Recent Financial Transactions</h3>
        </div>
        <table className="custom-table">
          <thead>
            <tr>
              <th>Transaction ID</th>
              <th>User Name</th>
              <th>Type</th>
              <th>Amount</th>
              <th>Status</th>
            </tr>
          </thead>
          <tbody>
            {transactions.map((t) => (
              <tr key={t.id}>
                <td style={{ fontWeight: 700, color: '#65756E' }}>{t.id}</td>
                <td style={{ fontWeight: 800, color: '#1C2A24' }}>{t.user}</td>
                <td style={{ fontWeight: 600 }}>{t.type}</td>
                <td style={{ fontWeight: 800, color: '#1B3B2B' }}>{t.amount}</td>
                <td>
                  <span className={`badge ${t.status === 'SUCCESS' ? 'badge-success' : 'badge-warning'}`}>
                    {t.status}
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

export default Financials;
