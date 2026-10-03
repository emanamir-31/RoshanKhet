import React, { useState, useEffect } from 'react';
import { MessageSquare, ThumbsUp, Trash2, Eye } from 'lucide-react';
import DataTable from '../components/DataTable';
import StatusBadge from '../components/StatusBadge';
import { communityApi, adminApi } from '../api';

const CommunityPage = () => {
  const [activeTab, setActiveTab] = useState('posts'); // 'posts' | 'comments'
  const [dataList, setDataList] = useState([]);
  const [loadError, setLoadError] = useState('');
  const [loading, setLoading] = useState(true);

  const fetchData = async () => {
    setLoading(true);
    setLoadError('');
    try {
      let res;
      if (activeTab === 'posts') {
        res = await communityApi.getPosts();
      } else {
        res = await communityApi.getComments();
      }
      setDataList(Array.isArray(res) ? res : res?.results || []);
    } catch (err) {
      console.error(`Error fetching community ${activeTab}:`, err);
      setLoadError('Unable to load records. Use Refresh to retry.');
    } finally {
      setLoading(false);
    }
  };

  useEffect(() => {
    fetchData();
  }, [activeTab]);

  const handleDeactivatePost = async (publicId) => {
    try {
      await adminApi.deactivatePost(publicId);
      fetchData();
    } catch (err) {
      console.error('Error deactivating post:', err);
    }
  };

  const handleActivatePost = async (publicId) => {
    try {
      await adminApi.activatePost(publicId);
      fetchData();
    } catch (err) {
      console.error('Error activating post:', err);
    }
  };

  const handleDeactivateComment = async (publicId) => {
    try {
      await adminApi.deactivateComment(publicId);
      fetchData();
    } catch (err) {
      console.error('Error deactivating comment:', err);
    }
  };

  const handleActivateComment = async (publicId) => {
    try {
      await adminApi.activateComment(publicId);
      fetchData();
    } catch (err) {
      console.error('Error activating comment:', err);
    }
  };

  const postColumns = [
    {
      title: 'Post Title & Topic',
      key: 'title',
      render: (val, row) => (
        <div>
          <div style={{ fontWeight: 700, color: '#1C2A24' }}>{val || 'Post'}</div>
          <div style={{ fontSize: '0.78rem', color: '#65756E' }}>
            Topic: {row.topic || 'General'} • Crop: {row.crop_type || 'General'}
          </div>
        </div>
      ),
    },
    {
      title: 'Author',
      key: 'author',
      render: (val) => <span style={{ fontWeight: 600 }}>{val?.full_name || val?.email || 'Author'}</span>,
    },
    {
      title: 'Content Preview',
      key: 'content',
      render: (val) => (
        <div style={{ fontSize: '0.82rem', color: '#65756E', maxWidth: '320px', overflow: 'hidden', textOverflow: 'ellipsis', whiteSpace: 'nowrap' }}>
          {val}
        </div>
      ),
    },
    {
      title: 'Status',
      key: 'is_active',
      render: (val) => <StatusBadge status={val ? 'ACTIVE' : 'INACTIVE'} />,
    },
    {
      title: 'Created Date',
      key: 'created_at',
      render: (val) => (val ? new Date(val).toLocaleDateString() : '-'),
    },
    {
      title: 'Actions',
      key: 'actions',
      sortable: false,
      render: (_, row) => (
        row.is_active ? (
          <button
            onClick={() => handleDeactivatePost(row.public_id)}
            style={{
              padding: '0.35rem 0.65rem',
              borderRadius: '6px',
              border: 'none',
              background: '#FCE8E6',
              color: '#C5221F',
              fontWeight: 700,
              fontSize: '0.78rem',
              cursor: 'pointer',
            }}
          >
            Deactivate
          </button>
        ) : (
          <button
            onClick={() => handleActivatePost(row.public_id)}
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
            Activate Post
          </button>
        )
      ),
    },
  ];

  const commentColumns = [
    {
      title: 'Comment Text',
      key: 'content',
      render: (val) => <span style={{ fontWeight: 600 }}>{val}</span>,
    },
    {
      title: 'Author',
      key: 'author',
      render: (val) => <span style={{ fontWeight: 600 }}>{val?.full_name || val?.email || 'Author'}</span>,
    },
    {
      title: 'Status',
      key: 'is_active',
      render: (val) => <StatusBadge status={val ? 'ACTIVE' : 'INACTIVE'} />,
    },
    {
      title: 'Actions',
      key: 'actions',
      sortable: false,
      render: (_, row) => (
        row.is_active ? (
          <button
            onClick={() => handleDeactivateComment(row.public_id)}
            style={{
              padding: '0.35rem 0.65rem',
              borderRadius: '6px',
              border: 'none',
              background: '#FCE8E6',
              color: '#C5221F',
              fontWeight: 700,
              fontSize: '0.78rem',
              cursor: 'pointer',
            }}
          >
            Deactivate
          </button>
        ) : (
          <button
            onClick={() => handleActivateComment(row.public_id)}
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
            Activate Comment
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
            Community Moderation & Forum
          </h2>
          <p style={{ fontSize: '0.88rem', color: '#65756E', margin: '0.2rem 0 0 0' }}>
            Moderate discussions, community posts, and comments across farmer groups.
          </p>
        </div>

        <div style={{ display: 'flex', background: '#EAEFEA', padding: '0.25rem', borderRadius: '10px' }}>
          <button
            onClick={() => setActiveTab('posts')}
            style={{
              padding: '0.55rem 1rem',
              borderRadius: '8px',
              fontWeight: 700,
              fontSize: '0.85rem',
              border: 'none',
              cursor: 'pointer',
              background: activeTab === 'posts' ? '#FFFFFF' : 'transparent',
              color: activeTab === 'posts' ? '#1C2A24' : '#65756E',
            }}
          >
            Posts
          </button>
          <button
            onClick={() => setActiveTab('comments')}
            style={{
              padding: '0.55rem 1rem',
              borderRadius: '8px',
              fontWeight: 700,
              fontSize: '0.85rem',
              border: 'none',
              cursor: 'pointer',
              background: activeTab === 'comments' ? '#FFFFFF' : 'transparent',
              color: activeTab === 'comments' ? '#1C2A24' : '#65756E',
            }}
          >
            Comments
          </button>
        </div>
      </div>

      <DataTable error={loadError}
        columns={activeTab === 'posts' ? postColumns : commentColumns}
        data={dataList}
        loading={loading}
        onRefresh={fetchData}
        searchPlaceholder={`Search community ${activeTab}...`}
      />
    </div>
  );
};

export default CommunityPage;
