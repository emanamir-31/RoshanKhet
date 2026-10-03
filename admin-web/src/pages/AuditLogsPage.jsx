import React, { useState, useEffect } from 'react';
import { ClipboardList, ShieldCheck, User, Calendar, Tag } from 'lucide-react';
import DataTable from '../components/DataTable';
import { adminApi } from '../api';

const AuditLogsPage = () => {
  const [logs, setLogs] = useState([]);
  const [loadError, setLoadError] = useState('');
  const [loading, setLoading] = useState(true);

  const fetchAuditLogs = async () => {
    setLoading(true);
    setLoadError('');
    try {
      const res = await adminApi.getAuditLogs();
      setLogs(Array.isArray(res) ? res : res?.results || []);
    } catch (err) {
      console.error('Error fetching audit logs:', err);
      setLoadError('Unable to load records. Use Refresh to retry.');
    } finally {
      setLoading(false);
    }
  };

  useEffect(() => {
    fetchAuditLogs();
  }, []);

  const columns = [
    {
      title: 'Action Badge',
      key: 'action',
      render: (val) => (
        <span
          style={{
            fontWeight: 800,
            fontSize: '0.8rem',
            padding: '0.25rem 0.65rem',
            borderRadius: '6px',
            background: '#1B3B2B',
            color: '#FFFFFF',
            letterSpacing: '0.02em',
          }}
        >
          {val}
        </span>
      ),
    },
    {
      title: 'Actor (Admin User)',
      key: 'actor_name',
      render: (val, row) => (
        <div>
          <div style={{ fontWeight: 700, color: '#1C2A24' }}>{val || row.actor_email || 'SuperAdmin'}</div>
          <div style={{ fontSize: '0.78rem', color: '#65756E' }}>{row.actor_email}</div>
        </div>
      ),
    },
    {
      title: 'Target Entity',
      key: 'target_type',
      render: (val, row) => (
        <div>
          <div style={{ fontWeight: 700, color: '#1C2A24' }}>{val}</div>
          <div style={{ fontSize: '0.78rem', color: '#65756E' }}>ID: {row.target_public_id?.substring(0, 12)}...</div>
        </div>
      ),
    },
    {
      title: 'Action Metadata',
      key: 'metadata',
      render: (val) => (
        <span style={{ fontSize: '0.78rem', color: '#65756E', fontFamily: 'monospace' }}>
          {val && Object.keys(val).length > 0 ? JSON.stringify(val) : '{}'}
        </span>
      ),
    },
    {
      title: 'Timestamp',
      key: 'created_at',
      render: (val) => (
        <span style={{ fontSize: '0.82rem', color: '#65756E' }}>
          {val ? new Date(val).toLocaleString() : '-'}
        </span>
      ),
    },
  ];

  return (
    <div style={{ display: 'flex', flexDirection: 'column', gap: '1.5rem' }}>
      <div>
        <h2 style={{ fontSize: '1.5rem', fontWeight: 800, color: '#1C2A24', margin: 0 }}>
          SuperAdmin Audit Trail Logs
        </h2>
        <p style={{ fontSize: '0.88rem', color: '#65756E', margin: '0.2rem 0 0 0' }}>
          Immutable system audit records tracking administrator actions, approvals, suspensions, and security events.
        </p>
      </div>

      <DataTable error={loadError}
        columns={columns}
        data={logs}
        loading={loading}
        onRefresh={fetchAuditLogs}
        searchPlaceholder="Search audit logs by action, actor, target..."
      />
    </div>
  );
};

export default AuditLogsPage;
