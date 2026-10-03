import React, { useState, useEffect } from 'react';
import { ShieldAlert, MessageSquare, CheckCircle, XCircle, Eye, AlertOctagon } from 'lucide-react';
import DataTable from '../components/DataTable';
import StatusBadge from '../components/StatusBadge';
import ConfirmDialog from '../components/ConfirmDialog';
import { adminApi } from '../api';

const ModerationPage = () => {
  const [activeTab, setActiveTab] = useState('reports'); // 'reports' | 'feedback'
  const [dataList, setDataList] = useState([]);
  const [loadError, setLoadError] = useState('');
  const [loading, setLoading] = useState(true);
  const [confirmModal, setConfirmModal] = useState({ open: false, item: null, action: null });
  const [actionLoading, setActionLoading] = useState(false);

  const fetchData = async () => {
    setLoading(true);
    setLoadError('');
    try {
      let res;
      if (activeTab === 'reports') {
        res = await adminApi.getReports();
      } else {
        res = await adminApi.getFeedback();
      }
      setDataList(Array.isArray(res) ? res : res?.results || []);
    } catch (err) {
      console.error(`Error fetching ${activeTab}:`, err);
      setLoadError('Unable to load records. Use Refresh to retry.');
    } finally {
      setLoading(false);
    }
  };

  useEffect(() => {
    fetchData();
  }, [activeTab]);

  const handleReview = async (item) => {
    try {
      await adminApi.reviewReport(item.public_id);
      fetchData();
    } catch (err) {
      console.error('Error marking report under review:', err);
    }
  };

  const handleResolveReport = async (notes) => {
    if (!confirmModal.item) return;
    setActionLoading(true);
    try {
      if (confirmModal.action === 'resolve-report') {
        await adminApi.resolveReport(confirmModal.item.public_id, notes);
      } else if (confirmModal.action === 'reject-report') {
        await adminApi.rejectReport(confirmModal.item.public_id, notes);
      } else if (confirmModal.action === 'resolve-feedback') {
        await adminApi.resolveFeedback(confirmModal.item.public_id);
      }
      await fetchData();
    } catch (err) {
      console.error('Error resolving report/feedback:', err);
      alert('Failed to resolve item.');
    } finally {
      setActionLoading(false);
      setConfirmModal({ open: false, item: null, action: null });
    }
  };

  const reportColumns = [
    {
      title: 'Target & Reason',
      key: 'reason',
      render: (val, row) => (
        <div>
          <div style={{ fontWeight: 700, color: '#1C2A24' }}>
            Target: {row.target_type || 'User Content'}
          </div>
          <div style={{ fontSize: '0.78rem', color: '#C5221F', fontWeight: 600 }}>
            Reason: {val || 'Policy Violation'}
          </div>
        </div>
      ),
    },
    {
      title: 'Reporter',
      key: 'reporter',
      render: (val) => <span style={{ fontWeight: 600 }}>{val?.full_name || val?.email || 'User'}</span>,
    },
    {
      title: 'Report Details',
      key: 'details',
      render: (val) => (
        <div style={{ fontSize: '0.82rem', color: '#65756E', maxWidth: '300px', overflow: 'hidden', textOverflow: 'ellipsis', whiteSpace: 'nowrap' }}>
          {val || 'No additional details.'}
        </div>
      ),
    },
    {
      title: 'Status',
      key: 'status',
      render: (val) => <StatusBadge status={val} />,
    },
    {
      title: 'Resolution Notes',
      key: 'resolution_notes',
      render: (val, row) => (
        <div>
          <div style={{ fontSize: '0.8rem', color: '#65756E' }}>{val || '-'}</div>
          {row.reviewed_by && (
            <div style={{ fontSize: '0.72rem', color: '#889890' }}>By: {row.reviewed_by.full_name || 'Admin'}</div>
          )}
        </div>
      ),
    },
    {
      title: 'Actions',
      key: 'actions',
      sortable: false,
      render: (_, row) => (
        <div style={{ display: 'flex', gap: '0.4rem' }}>
          {row.status === 'OPEN' && (
            <button
              onClick={() => handleReview(row)}
              style={{
                padding: '0.35rem 0.65rem',
                borderRadius: '6px',
                border: 'none',
                background: '#F3E8FD',
                color: '#7B1FA2',
                fontWeight: 700,
                fontSize: '0.78rem',
                cursor: 'pointer',
              }}
            >
              Review
            </button>
          )}
          {row.status !== 'RESOLVED' && (
            <button
              onClick={() => setConfirmModal({ open: true, item: row, action: 'resolve-report' })}
              style={{
                padding: '0.35rem 0.65rem',
                borderRadius: '6px',
                border: 'none',
                background: '#E6F4EA',
                color: '#137333',
                fontWeight: 700,
                fontSize: '0.78rem',
                cursor: 'pointer',
              }}
            >
              Resolve
            </button>
          )}
        </div>
      ),
    },
  ];

  const feedbackColumns = [
    {
      title: 'Subject & Category',
      key: 'subject',
      render: (val, row) => (
        <div>
          <div style={{ fontWeight: 700, color: '#1C2A24' }}>{val || 'User Feedback'}</div>
          <div style={{ fontSize: '0.78rem', color: '#65756E' }}>Category: {row.category}</div>
        </div>
      ),
    },
    {
      title: 'User',
      key: 'user',
      render: (val) => <span style={{ fontWeight: 600 }}>{val?.full_name || val?.email || 'User'}</span>,
    },
    {
      title: 'Message',
      key: 'message',
      render: (val) => (
        <div style={{ fontSize: '0.82rem', color: '#65756E', maxWidth: '320px', overflow: 'hidden', textOverflow: 'ellipsis', whiteSpace: 'nowrap' }}>
          {val}
        </div>
      ),
    },
    {
      title: 'Status',
      key: 'status',
      render: (val) => <StatusBadge status={val} />,
    },
    {
      title: 'Actions',
      key: 'actions',
      sortable: false,
      render: (_, row) => (
        row.status !== 'RESOLVED' && (
          <button
            onClick={() => setConfirmModal({ open: true, item: row, action: 'resolve-feedback' })}
            style={{
              padding: '0.35rem 0.65rem',
              borderRadius: '6px',
              border: 'none',
              background: '#E6F4EA',
              color: '#137333',
              fontWeight: 700,
              fontSize: '0.78rem',
              cursor: 'pointer',
            }}
          >
            Mark Resolved
          </button>
        )
      ),
    },
  ];

  return (
    <div style={{ display: 'flex', flexDirection: 'column', gap: '1.5rem' }}>
      <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center' }}>
        <div>
          <h2 style={{ fontSize: '1.5rem', fontWeight: 800, color: '#1C2A24', margin: 0 }}>
            Support & Moderation Console
          </h2>
          <p style={{ fontSize: '0.88rem', color: '#65756E', margin: '0.2rem 0 0 0' }}>
            High-priority queue for resolving user reports, content violations, and feedback.
          </p>
        </div>

        <div style={{ display: 'flex', background: '#EAEFEA', padding: '0.25rem', borderRadius: '10px' }}>
          <button
            onClick={() => setActiveTab('reports')}
            style={{
              padding: '0.55rem 1rem',
              borderRadius: '8px',
              fontWeight: 700,
              fontSize: '0.85rem',
              border: 'none',
              cursor: 'pointer',
              background: activeTab === 'reports' ? '#FFFFFF' : 'transparent',
              color: activeTab === 'reports' ? '#1C2A24' : '#65756E',
            }}
          >
            Reports Queue
          </button>
          <button
            onClick={() => setActiveTab('feedback')}
            style={{
              padding: '0.55rem 1rem',
              borderRadius: '8px',
              fontWeight: 700,
              fontSize: '0.85rem',
              border: 'none',
              cursor: 'pointer',
              background: activeTab === 'feedback' ? '#FFFFFF' : 'transparent',
              color: activeTab === 'feedback' ? '#1C2A24' : '#65756E',
            }}
          >
            User Feedback
          </button>
        </div>
      </div>

      <DataTable error={loadError}
        columns={activeTab === 'reports' ? reportColumns : feedbackColumns}
        data={dataList}
        loading={loading}
        onRefresh={fetchData}
        searchPlaceholder={`Search ${activeTab}...`}
      />

      <ConfirmDialog
        isOpen={confirmModal.open}
        onClose={() => setConfirmModal({ open: false, item: null, action: null })}
        onConfirm={handleResolveReport}
        title="Resolve Moderation Item"
        message="Please add resolution notes for audit tracking."
        confirmText="Resolve Item"
        confirmColor="#1B3B2B"
        requireReason={activeTab === 'reports'}
        reasonPlaceholder="Describe action taken (e.g. Issue resolved, warning sent to seller)..."
        loading={actionLoading}
      />
    </div>
  );
};

export default ModerationPage;
