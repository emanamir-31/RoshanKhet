import React, { useState, useEffect, useRef } from 'react';
import { Bell, Smartphone, Send, Plus, X } from 'lucide-react';
import DataTable from '../components/DataTable';
import StatusBadge from '../components/StatusBadge';
import { notificationApi, adminApi } from '../api';

const CommunicationPage = () => {
  const [notifications, setNotifications] = useState([]);
  const [loadError, setLoadError] = useState('');
  const [loading, setLoading] = useState(true);
  const [modalOpen, setModalOpen] = useState(false);
  const [sendLoading, setSendLoading] = useState(false);

  const [formData, setFormData] = useState({
    title: '',
    body: '',
    type: 'SYSTEM',
    target_role: 'ALL',
  });

  const fetchNotifications = async () => {
    setLoading(true);
    setLoadError('');
    try {
      const res = await notificationApi.getNotifications();
      setNotifications(Array.isArray(res) ? res : res?.results || []);
    } catch (err) {
      console.error('Error fetching notifications:', err);
      setLoadError('Unable to load records. Use Refresh to retry.');
    } finally {
      setLoading(false);
    }
  };

  useEffect(() => {
    fetchNotifications();
  }, []);

  const handleSendBroadcastLock = useRef(false);
  const handleSendBroadcast = async (e) => {
    e.preventDefault();
    if (!formData.title.trim() || !formData.body.trim()) { alert('Title and message are required.'); return; }
    if (handleSendBroadcastLock.current) return;
    handleSendBroadcastLock.current = true;
    setSendLoading(true);
    try {
      const res = await adminApi.broadcastNotification({ ...formData, title: formData.title.trim(), body: formData.body.trim() });
      alert(res.detail || 'Notification broadcast successfully sent!');
      setModalOpen(false);
      setFormData({
        title: '',
        body: '',
        type: 'SYSTEM',
        target_role: 'ALL',
      });
      await fetchNotifications();
    } catch (err) {
      console.error('Error sending broadcast:', err);
      alert(err.response?.data?.detail || 'Failed to send notification broadcast.');
    } finally {
      handleSendBroadcastLock.current = false;
      setSendLoading(false);
    }
  };

  const columns = [
    {
      title: 'Title & Notification Body',
      key: 'title',
      render: (val, row) => (
        <div>
          <div style={{ fontWeight: 700, color: '#1C2A24' }}>{val || 'Notification'}</div>
          <div style={{ fontSize: '0.78rem', color: '#65756E' }}>{row.body}</div>
        </div>
      ),
    },
    {
      title: 'Type',
      key: 'type',
      render: (val) => <span style={{ fontWeight: 700, color: '#1B3B2B' }}>{val || 'General'}</span>,
    },
    {
      title: 'Recipient User',
      key: 'user',
      render: (val) => <span style={{ fontWeight: 600 }}>{val?.full_name || val?.email || 'User'}</span>,
    },
    {
      title: 'Read State',
      key: 'is_read',
      render: (val) => <StatusBadge status={val ? 'APPROVED' : 'PENDING'} customLabel={val ? 'Read' : 'Unread'} />,
    },
    {
      title: 'Created Date',
      key: 'created_at',
      render: (val) => (val ? new Date(val).toLocaleString() : '-'),
    },
  ];

  return (
    <div style={{ display: 'flex', flexDirection: 'column', gap: '1.5rem' }}>
      <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center' }}>
        <div>
          <h2 style={{ fontSize: '1.5rem', fontWeight: 800, color: '#1C2A24', margin: 0 }}>
            Notifications & Mobile Broadcasts
          </h2>
          <p style={{ fontSize: '0.88rem', color: '#65756E', margin: '0.2rem 0 0 0' }}>
            Broadcast platform notifications to mobile Flutter app users, farmers, and buyers.
          </p>
        </div>

        <button
          onClick={() => setModalOpen(true)}
          className="btn-primary"
          style={{ display: 'inline-flex', alignItems: 'center', gap: '0.4rem' }}
        >
          <Send size={16} /> Send Broadcast Notification
        </button>
      </div>

      <DataTable error={loadError}
        columns={columns}
        data={notifications}
        loading={loading}
        onRefresh={fetchNotifications}
        searchPlaceholder="Search notifications..."
      />

      {/* Broadcast Notification Modal */}
      {modalOpen && (
        <div style={{ position: 'fixed', inset: 0, background: 'rgba(0,0,0,0.5)', zIndex: 1000, display: 'flex', alignItems: 'center', justifyContent: 'center' }}>
          <div style={{ background: '#FFFFFF', borderRadius: '16px', width: '520px', maxWidth: '90%', padding: '1.75rem', boxShadow: '0 20px 25px -5px rgba(0,0,0,0.1)' }}>
            <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', marginBottom: '1.25rem' }}>
              <h3 style={{ fontSize: '1.2rem', fontWeight: 800, color: '#1C2A24', margin: 0 }}>
                Broadcast Notification to Mobile App
              </h3>
              <button onClick={() => setModalOpen(false)} style={{ border: 'none', background: 'transparent', cursor: 'pointer' }}>
                <X size={20} color="#65756E" />
              </button>
            </div>

            <form onSubmit={handleSendBroadcast} style={{ display: 'flex', flexDirection: 'column', gap: '1rem' }}>
              <div>
                <label style={{ display: 'block', fontSize: '0.8rem', fontWeight: 700, color: '#1C2A24', marginBottom: '0.3rem' }}>Notification Title</label>
                <input
                  type="text"
                  required
                  value={formData.title}
                  onChange={(e) => setFormData({ ...formData, title: e.target.value })}
                  style={{ width: '100%', padding: '0.6rem', borderRadius: '8px', border: '1px solid #E6ECE8' }}
                  placeholder="e.g. Mandi Price Advisory or Wheat Rust Alert"
                />
              </div>

              <div>
                <label style={{ display: 'block', fontSize: '0.8rem', fontWeight: 700, color: '#1C2A24', marginBottom: '0.3rem' }}>Notification Body Message</label>
                <textarea
                  required
                  rows={3}
                  value={formData.body}
                  onChange={(e) => setFormData({ ...formData, body: e.target.value })}
                  style={{ width: '100%', padding: '0.6rem', borderRadius: '8px', border: '1px solid #E6ECE8' }}
                  placeholder="Enter message details that will appear on Flutter app push alerts..."
                />
              </div>

              <div style={{ display: 'grid', gridTemplateColumns: '1fr 1fr', gap: '1rem' }}>
                <div>
                  <label style={{ display: 'block', fontSize: '0.8rem', fontWeight: 700, color: '#1C2A24', marginBottom: '0.3rem' }}>Notification Type</label>
                  <select
                    value={formData.type}
                    onChange={(e) => setFormData({ ...formData, type: e.target.value })}
                    style={{ width: '100%', padding: '0.6rem', borderRadius: '8px', border: '1px solid #E6ECE8' }}
                  >
                    <option value="SYSTEM">System Announcement</option>
                    <option value="DISEASE_ALERT">Disease Alert</option>
                    <option value="PRICE">Mandi Price Alert</option>
                    <option value="ORDER">Order Update</option>
                    <option value="WEATHER">Weather Advisory</option>
                    <option value="COMMUNITY">Community Announcement</option>
                  </select>
                </div>

                <div>
                  <label style={{ display: 'block', fontSize: '0.8rem', fontWeight: 700, color: '#1C2A24', marginBottom: '0.3rem' }}>Target Audience</label>
                  <select
                    value={formData.target_role}
                    onChange={(e) => setFormData({ ...formData, target_role: e.target.value })}
                    style={{ width: '100%', padding: '0.6rem', borderRadius: '8px', border: '1px solid #E6ECE8' }}
                  >
                    <option value="ALL">All Mobile App Users</option>
                    <option value="FARMER">Farmers Only</option>
                    <option value="BUYER">Buyers Only</option>
                    <option value="EXPERT">Experts / Agronomists Only</option>
                  </select>
                </div>
              </div>

              <div style={{ display: 'flex', justifyContent: 'flex-end', gap: '0.75rem', marginTop: '1rem' }}>
                <button type="button" onClick={() => setModalOpen(false)} style={{ padding: '0.6rem 1.2rem', borderRadius: '8px', border: '1px solid #E6ECE8', background: '#FFFFFF', fontWeight: 700, cursor: 'pointer' }}>
                  Cancel
                </button>
                <button type="submit" disabled={sendLoading} className="btn-primary" style={{ display: 'inline-flex', alignItems: 'center', gap: '0.4rem' }}>
                  <Send size={16} /> {sendLoading ? 'Dispatching...' : 'Dispatch Broadcast'}
                </button>
              </div>
            </form>
          </div>
        </div>
      )}
    </div>
  );
};

export default CommunicationPage;
