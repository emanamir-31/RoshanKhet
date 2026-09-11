import React, { useState, useEffect } from 'react';
import { User, Shield, CheckCircle, XCircle, MapPin, Mail, Phone, Calendar, Eye, UserPlus, ShieldOff, Save, X, AlertTriangle, Link2, Users as UsersIcon, ShieldAlert } from 'lucide-react';
import DataTable from '../components/DataTable';
import StatusBadge from '../components/StatusBadge';
import DetailDrawer from '../components/DetailDrawer';
import ConfirmDialog from '../components/ConfirmDialog';
import { adminApi } from '../api';
import { database, ref, set, update, auth, createUserWithEmailAndPassword } from '../firebase';

const Users = () => {
  const currentUser = (() => {
    try {
      const saved = localStorage.getItem('admin_user');
      return saved ? JSON.parse(saved) : null;
    } catch {
      return null;
    }
  })();
  const isSuperAdmin = currentUser?.role === 'SUPER_ADMIN' || currentUser?.is_superuser;

  const [allUsers, setAllUsers] = useState([]);
  const [matchedUsers, setMatchedUsers] = useState([]);
  const [unmatchedUsers, setUnmatchedUsers] = useState([]);
  const [summary, setSummary] = useState(null);
  const [activeTab, setActiveTab] = useState('all'); // 'all' | 'matched' | 'unmatched'
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState(null);
  const [selectedUser, setSelectedUser] = useState(null);
  const [drawerOpen, setDrawerOpen] = useState(false);
  const [confirmModal, setConfirmModal] = useState({ open: false, user: null, action: null });
  const [addAdminModal, setAddAdminModal] = useState(false);
  const [actionLoading, setActionLoading] = useState(false);

  const [adminForm, setAdminForm] = useState({
    email: '',
    password: '',
    full_name: '',
    phone: '',
    city: 'Faisalabad',
  });

  const syncToFirebase = (userList) => {
    if (!userList || !userList.length) return;
    userList.forEach((u) => {
      if (!u.email) return;
      const userKey = u.public_id || String(u.email).replace(/[.#$\[\]]/g, '_');
      set(ref(database, `users/${userKey}`), {
        public_id: u.public_id || '',
        email: u.email,
        firebase_uid: u.firebase_uid || '',
        full_name: u.full_name || 'No record in DB',
        role: u.role || 'No record in DB',
        is_active: u.is_active !== false,
        email_verified: u.email_verified || false,
        city: u.city || '',
        district: u.district || '',
        province: u.province || '',
        matched: u.matched !== false,
        match_status: u.match_status || 'MATCHED',
        date_joined: u.date_joined || new Date().toISOString(),
      });
    });
  };

  const fetchUsers = async () => {
    setLoading(true);
    setError(null);
    try {
      const data = await adminApi.getUsers();
      if (data && data.results) {
        setAllUsers(data.results);
        setMatchedUsers(data.matched_users || []);
        setUnmatchedUsers(data.unmatched_firebase_users || []);
        setSummary(data.summary || null);
        syncToFirebase(data.matched_users || data.results);
      } else if (Array.isArray(data)) {
        setAllUsers(data);
        setMatchedUsers(data.filter((u) => u.matched));
        setUnmatchedUsers(data.filter((u) => !u.matched));
      }
    } catch (err) {
      console.error('Error fetching users:', err);
      setError(err.response?.data?.detail || 'Failed to retrieve registered users from Firebase Authentication.');
    } finally {
      setLoading(false);
    }
  };

  useEffect(() => {
    fetchUsers();
  }, []);

  const handleToggleState = async () => {
    if (!confirmModal.user || !confirmModal.user.public_id) {
      alert('Cannot toggle state for a user without a PostgreSQL record.');
      return;
    }
    setActionLoading(true);
    try {
      if (confirmModal.action === 'suspend') {
        await adminApi.suspendUser(confirmModal.user.public_id);
      } else {
        await adminApi.activateUser(confirmModal.user.public_id);
      }
      
      const userKey = confirmModal.user.public_id || String(confirmModal.user.email).replace(/[.#$\[\]]/g, '_');
      await update(ref(database, `users/${userKey}`), {
        is_active: confirmModal.action === 'activate',
      });

      if (selectedUser && selectedUser.public_id === confirmModal.user.public_id) {
        setSelectedUser((prev) => ({ ...prev, is_active: confirmModal.action === 'activate' }));
      }
      await fetchUsers();
    } catch (err) {
      console.error('Error toggling user state:', err);
      alert(err.response?.data?.detail || 'Failed to update user status.');
    } finally {
      setActionLoading(false);
      setConfirmModal({ open: false, user: null, action: null });
    }
  };

  const handleAddAdminSubmit = async (e) => {
    e.preventDefault();
    setActionLoading(true);
    try {
      const pgUser = await adminApi.createAdmin({
        email: adminForm.email,
        password: adminForm.password,
        full_name: adminForm.full_name,
        phone: adminForm.phone,
        city: adminForm.city,
      });

      const userKey = pgUser.public_id || String(adminForm.email).replace(/[.#$\[\]]/g, '_');
      await set(ref(database, `users/${userKey}`), {
        public_id: pgUser.public_id,
        email: pgUser.email,
        firebase_uid: pgUser.firebase_uid || '',
        full_name: pgUser.full_name || adminForm.full_name,
        role: 'ADMIN',
        is_active: true,
        email_verified: true,
        phone: pgUser.phone || '',
        city: pgUser.city || '',
        matched: true,
        match_status: 'MATCHED',
        date_joined: pgUser.date_joined || new Date().toISOString(),
      });

      alert(`Admin privileges granted successfully to '${pgUser.full_name}' (${pgUser.email})!`);
      setAddAdminModal(false);
      setAdminForm({ email: '', password: '', full_name: '', phone: '', city: 'Faisalabad' });
      await fetchUsers();
    } catch (err) {
      console.error('Error creating new admin:', err);
      alert(err.response?.data?.detail || 'Failed to create new admin user.');
    } finally {
      setActionLoading(false);
    }
  };

  const handleRemoveAdmin = async (user) => {
    if (!user.public_id) {
      alert('Cannot remove user without a PostgreSQL record.');
      return;
    }
    if (user.email?.toLowerCase() === currentUser?.email?.toLowerCase()) {
      alert('Super Admins cannot remove their own account.');
      return;
    }
    if (user.role === 'SUPER_ADMIN') {
      alert('The protected Super Admin account cannot be removed.');
      return;
    }
    if (!window.confirm(`Are you sure you want to remove admin '${user.full_name}' (${user.email})?`)) return;
    setActionLoading(true);
    try {
      await adminApi.deleteAdmin(user.public_id);
      alert(`Admin '${user.email}' removed successfully.`);
      await fetchUsers();
    } catch (err) {
      console.error('Error removing admin:', err);
      alert(err.response?.data?.detail || 'Failed to remove admin user.');
    } finally {
      setActionLoading(false);
    }
  };

  const renderMatchBadge = (matchStatus) => {
    if (matchStatus === 'MATCHED') {
      return (
        <span style={{ fontWeight: 700, fontSize: '0.75rem', padding: '0.2rem 0.55rem', borderRadius: '6px', background: '#E6F4EA', color: '#137333', display: 'inline-flex', alignItems: 'center', gap: '0.25rem' }}>
          <CheckCircle size={12} /> Matched (Firebase + DB)
        </span>
      );
    }
    return (
      <span style={{ fontWeight: 700, fontSize: '0.75rem', padding: '0.2rem 0.55rem', borderRadius: '6px', background: '#FEF7E0', color: '#B06000', display: 'inline-flex', alignItems: 'center', gap: '0.25rem' }}>
        <AlertTriangle size={12} /> Unmatched (No record in DB)
      </span>
    );
  };

  const columns = [
    {
      title: 'User Name & Email',
      key: 'full_name',
      render: (_, row) => (
        <div style={{ display: 'flex', alignItems: 'center', gap: '0.75rem' }}>
          <div
            style={{
              width: '38px',
              height: '38px',
              borderRadius: '50%',
              background: row.role === 'SUPER_ADMIN' ? '#6B21A8' : row.role === 'ADMIN' ? '#D97706' : row.match_status === 'FIREBASE_ONLY' ? '#65756E' : '#1B3B2B',
              color: '#FFFFFF',
              fontWeight: 800,
              display: 'flex',
              alignItems: 'center',
              justifyContent: 'center',
              fontSize: '0.9rem',
            }}
          >
            {(row.full_name && row.full_name !== 'No record in DB') ? row.full_name.charAt(0).toUpperCase() : row.email.charAt(0).toUpperCase()}
          </div>
          <div>
            <div style={{ fontWeight: 700, fontSize: '0.9rem', color: row.full_name === 'No record in DB' ? '#65756E' : '#1C2A24', fontStyle: row.full_name === 'No record in DB' ? 'italic' : 'normal' }}>
              {row.full_name || 'No record in DB'}
            </div>
            <div style={{ fontSize: '0.78rem', color: '#65756E' }}>{row.email}</div>
          </div>
        </div>
      ),
    },
    {
      title: 'Match Status',
      key: 'match_status',
      render: (val, row) => renderMatchBadge(row.match_status || (row.matched ? 'MATCHED' : 'FIREBASE_ONLY')),
    },
    {
      title: 'Role',
      key: 'role',
      render: (val) => {
        if (val === 'SUPER_ADMIN') {
          return (
            <span style={{ fontWeight: 800, fontSize: '0.8rem', padding: '0.25rem 0.65rem', borderRadius: '6px', background: '#F3E8FF', color: '#6B21A8', border: '1px solid #D8B4FE', display: 'inline-flex', alignItems: 'center', gap: '0.25rem' }}>
              <Shield size={13} /> SUPER ADMIN
            </span>
          );
        }
        return (
          <span
            style={{
              fontWeight: 800,
              fontSize: '0.8rem',
              padding: '0.25rem 0.6rem',
              borderRadius: '6px',
              background: val === 'ADMIN' ? '#FEF3C7' : val === 'No record in DB' ? '#F4F6F5' : '#E8F5E9',
              color: val === 'ADMIN' ? '#92400E' : val === 'No record in DB' ? '#65756E' : '#1B3B2B',
              fontStyle: val === 'No record in DB' ? 'italic' : 'normal',
            }}
          >
            {val || 'No record in DB'}
          </span>
        );
      },
    },
    {
      title: 'Location',
      key: 'city',
      render: (_, row) => (
        <div style={{ fontSize: '0.82rem', color: row.city === 'No record in DB' ? '#9CA3AF' : '#65756E', fontStyle: row.city === 'No record in DB' ? 'italic' : 'normal' }}>
          {[row.city, row.district, row.province].filter((x) => x && x !== 'No record in DB').join(', ') || (row.city || 'No record in DB')}
        </div>
      ),
    },
    {
      title: 'Verification',
      key: 'email_verified',
      render: (val) => (
        <StatusBadge status={val ? 'VERIFIED' : 'UNVERIFIED'} />
      ),
    },
    {
      title: 'Status',
      key: 'is_active',
      render: (val) => (
        <StatusBadge status={val !== false ? 'ACTIVE' : 'SUSPENDED'} />
      ),
    },
    {
      title: 'Joined Date',
      key: 'date_joined',
      render: (val) => (
        <span style={{ fontSize: '0.82rem', color: '#65756E' }}>
          {val ? new Date(val).toLocaleDateString() : '-'}
        </span>
      ),
    },
    {
      title: 'Actions',
      key: 'actions',
      sortable: false,
      render: (_, row) => {
        const isSelf = row.email?.toLowerCase() === currentUser?.email?.toLowerCase();
        const isProtectedSuperAdmin = row.role === 'SUPER_ADMIN';

        return (
          <div style={{ display: 'flex', gap: '0.4rem', flexWrap: 'wrap' }}>
            {isSuperAdmin && row.public_id && (
              (isSelf || isProtectedSuperAdmin) ? (
                <span style={{ fontSize: '0.72rem', fontWeight: 700, padding: '0.3rem 0.5rem', background: '#F3F4F6', color: '#9CA3AF', borderRadius: '6px' }}>
                  Protected
                </span>
              ) : (
                row.is_active !== false ? (
                  <button
                    onClick={(e) => {
                      e.stopPropagation();
                      setConfirmModal({ open: true, user: row, action: 'suspend' });
                    }}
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
                    Suspend
                  </button>
                ) : (
                  <button
                    onClick={(e) => {
                      e.stopPropagation();
                      setConfirmModal({ open: true, user: row, action: 'activate' });
                    }}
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
                    Activate
                  </button>
                )
              )
            )}

            {isSuperAdmin && row.public_id && row.role === 'ADMIN' && (
              <button
                onClick={(e) => {
                  e.stopPropagation();
                  handleRemoveAdmin(row);
                }}
                style={{
                  padding: '0.35rem 0.65rem',
                  borderRadius: '6px',
                  border: 'none',
                  background: '#FEE2E2',
                  color: '#991B1B',
                  fontWeight: 700,
                  fontSize: '0.78rem',
                  cursor: 'pointer',
                  display: 'inline-flex',
                  alignItems: 'center',
                  gap: '0.2rem',
                }}
              >
                <ShieldOff size={13} /> Remove
              </button>
            )}

            <button
              onClick={(e) => {
                e.stopPropagation();
                setSelectedUser(row);
                setDrawerOpen(true);
              }}
              style={{
                padding: '0.35rem 0.65rem',
                borderRadius: '6px',
                border: '1px solid #E6ECE8',
                background: '#FFFFFF',
                color: '#1B3B2B',
                fontWeight: 700,
                fontSize: '0.78rem',
                cursor: 'pointer',
                display: 'inline-flex',
                alignItems: 'center',
                gap: '0.25rem',
              }}
            >
              <Eye size={13} /> View
            </button>
          </div>
        );
      },
    },
  ];

  const getActiveTabUsers = () => {
    if (activeTab === 'matched') return matchedUsers;
    if (activeTab === 'unmatched') return unmatchedUsers;
    return allUsers;
  };

  return (
    <div style={{ display: 'flex', flexDirection: 'column', gap: '1.5rem' }}>
      <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', flexWrap: 'wrap', gap: '1rem' }}>
        <div>
          <h2 style={{ fontSize: '1.5rem', fontWeight: 800, color: '#1C2A24', margin: 0 }}>
            Users & Roles Directory
          </h2>
          <p style={{ fontSize: '0.88rem', color: '#65756E', margin: '0.2rem 0 0 0' }}>
            Firebase Authentication registered accounts matched with PostgreSQL user profile records.
          </p>
        </div>

        {isSuperAdmin && (
          <button
            onClick={() => setAddAdminModal(true)}
            className="btn-primary"
            style={{ display: 'inline-flex', alignItems: 'center', gap: '0.4rem' }}
          >
            <UserPlus size={16} /> + Add New Admin
          </button>
        )}
      </div>

      {/* Summary Metrics Banner */}
      {summary && (
        <div style={{ display: 'grid', gridTemplateColumns: 'repeat(auto-fit, minmax(200px, 1fr))', gap: '1rem' }}>
          <div style={{ background: '#FFFFFF', border: '1px solid #E6ECE8', borderRadius: '12px', padding: '1rem' }}>
            <div style={{ fontSize: '0.78rem', color: '#65756E', fontWeight: 700 }}>Total Firebase Users</div>
            <div style={{ fontSize: '1.6rem', fontWeight: 800, color: '#1C2A24', marginTop: '0.2rem' }}>
              {summary.total_firebase_users}
            </div>
          </div>
          <div style={{ background: '#FFFFFF', border: '1px solid #CEEAD6', borderRadius: '12px', padding: '1rem' }}>
            <div style={{ fontSize: '0.78rem', color: '#137333', fontWeight: 700 }}>Verified Matched (Firebase + DB)</div>
            <div style={{ fontSize: '1.6rem', fontWeight: 800, color: '#137333', marginTop: '0.2rem' }}>
              {summary.total_matched_users}
            </div>
          </div>
          <div style={{ background: '#FFFFFF', border: '1px solid #FCE8E6', borderRadius: '12px', padding: '1rem' }}>
            <div style={{ fontSize: '0.78rem', color: '#B06000', fontWeight: 700 }}>Unmatched (No Record in DB)</div>
            <div style={{ fontSize: '1.6rem', fontWeight: 800, color: '#B06000', marginTop: '0.2rem' }}>
              {summary.total_unmatched_firebase}
            </div>
          </div>
          <div style={{ background: '#FFFFFF', border: '1px solid #E6ECE8', borderRadius: '12px', padding: '1rem' }}>
            <div style={{ fontSize: '0.78rem', color: '#65756E', fontWeight: 700 }}>Excluded PostgreSQL Only</div>
            <div style={{ fontSize: '1.6rem', fontWeight: 800, color: '#65756E', marginTop: '0.2rem' }}>
              {summary.excluded_db_only_count}
            </div>
          </div>
        </div>
      )}

      {/* Error Alert Banner */}
      {error && (
        <div style={{ padding: '1rem', borderRadius: '12px', background: '#FCE8E6', border: '1px solid #FAD2CF', color: '#C5221F', display: 'flex', alignItems: 'center', gap: '0.75rem' }}>
          <ShieldAlert size={22} />
          <div>
            <div style={{ fontWeight: 800, fontSize: '0.95rem' }}>Firebase Authentication Retrieval Error</div>
            <div style={{ fontSize: '0.85rem', marginTop: '0.15rem' }}>{error}</div>
          </div>
        </div>
      )}

      {/* Section Navigation Tabs */}
      <div style={{ display: 'flex', gap: '0.5rem', borderBottom: '1px solid #E6ECE8', paddingBottom: '0.5rem' }}>
        <button
          onClick={() => setActiveTab('all')}
          style={{
            padding: '0.55rem 1.1rem',
            borderRadius: '8px',
            border: 'none',
            background: activeTab === 'all' ? '#1B3B2B' : 'transparent',
            color: activeTab === 'all' ? '#FFFFFF' : '#65756E',
            fontWeight: 700,
            cursor: 'pointer',
            fontSize: '0.88rem',
            display: 'inline-flex',
            alignItems: 'center',
            gap: '0.4rem',
          }}
        >
          <UsersIcon size={15} /> All Firebase Records ({allUsers.length})
        </button>

        <button
          onClick={() => setActiveTab('matched')}
          style={{
            padding: '0.55rem 1.1rem',
            borderRadius: '8px',
            border: 'none',
            background: activeTab === 'matched' ? '#1B3B2B' : 'transparent',
            color: activeTab === 'matched' ? '#FFFFFF' : '#65756E',
            fontWeight: 700,
            cursor: 'pointer',
            fontSize: '0.88rem',
            display: 'inline-flex',
            alignItems: 'center',
            gap: '0.4rem',
          }}
        >
          <CheckCircle size={15} /> Verified Matched ({matchedUsers.length})
        </button>

        <button
          onClick={() => setActiveTab('unmatched')}
          style={{
            padding: '0.55rem 1.1rem',
            borderRadius: '8px',
            border: 'none',
            background: activeTab === 'unmatched' ? '#FEF7E0' : 'transparent',
            color: activeTab === 'unmatched' ? '#B06000' : '#65756E',
            fontWeight: 700,
            cursor: 'pointer',
            fontSize: '0.88rem',
            display: 'inline-flex',
            alignItems: 'center',
            gap: '0.4rem',
          }}
        >
          <AlertTriangle size={15} /> Unmatched (No Record in DB) ({unmatchedUsers.length})
        </button>
      </div>

      <DataTable
        columns={columns}
        data={getActiveTabUsers()}
        loading={loading}
        onRefresh={fetchUsers}
        searchPlaceholder="Search Firebase accounts by email, name..."
        filters={[
          {
            key: 'role',
            label: 'Role',
            options: [
              { value: 'ADMIN', label: 'Admin' },
              { value: 'FARMER', label: 'Farmer' },
              { value: 'BUYER', label: 'Buyer' },
              { value: 'EXPERT', label: 'Expert' },
              { value: 'No record in DB', label: 'No record in DB' },
            ],
          },
          {
            key: 'is_active',
            label: 'Account Status',
            options: [
              { value: 'true', label: 'Active' },
              { value: 'false', label: 'Suspended' },
            ],
          },
        ]}
        onRowClick={(row) => {
          setSelectedUser(row);
          setDrawerOpen(true);
        }}
      />

      {/* Add New Admin Modal */}
      {addAdminModal && (
        <div style={{ position: 'fixed', inset: 0, background: 'rgba(0,0,0,0.5)', zIndex: 1000, display: 'flex', alignItems: 'center', justifyContent: 'center' }}>
          <div style={{ background: '#FFFFFF', borderRadius: '16px', width: '520px', maxWidth: '90%', padding: '1.75rem', boxShadow: '0 20px 25px -5px rgba(0,0,0,0.1)' }}>
            <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', marginBottom: '1.25rem' }}>
              <h3 style={{ fontSize: '1.2rem', fontWeight: 800, color: '#1C2A24', margin: 0, display: 'flex', alignItems: 'center', gap: '0.5rem' }}>
                <UserPlus size={20} color="#1B3B2B" /> Register New Admin Account
              </h3>
              <button onClick={() => setAddAdminModal(false)} style={{ border: 'none', background: 'transparent', cursor: 'pointer' }}>
                <X size={20} color="#65756E" />
              </button>
            </div>

            <form onSubmit={handleAddAdminSubmit} style={{ display: 'flex', flexDirection: 'column', gap: '1rem' }}>
              <div>
                <label style={{ display: 'block', fontSize: '0.8rem', fontWeight: 700, color: '#1C2A24', marginBottom: '0.3rem' }}>Admin Full Name</label>
                <input
                  type="text"
                  required
                  value={adminForm.full_name}
                  onChange={(e) => setAdminForm({ ...adminForm, full_name: e.target.value })}
                  style={{ width: '100%', padding: '0.6rem', borderRadius: '8px', border: '1px solid #E6ECE8' }}
                  placeholder="e.g. Dr. Salman Malik"
                />
              </div>

              <div>
                <label style={{ display: 'block', fontSize: '0.8rem', fontWeight: 700, color: '#1C2A24', marginBottom: '0.3rem' }}>Admin Email Address</label>
                <input
                  type="email"
                  required
                  value={adminForm.email}
                  onChange={(e) => setAdminForm({ ...adminForm, email: e.target.value })}
                  style={{ width: '100%', padding: '0.6rem', borderRadius: '8px', border: '1px solid #E6ECE8' }}
                  placeholder="e.g. salman.admin@roshankhet.com"
                />
              </div>

              <div>
                <label style={{ display: 'block', fontSize: '0.8rem', fontWeight: 700, color: '#1C2A24', marginBottom: '0.3rem' }}>Login Password</label>
                <input
                  type="password"
                  required
                  value={adminForm.password}
                  onChange={(e) => setAdminForm({ ...adminForm, password: e.target.value })}
                  style={{ width: '100%', padding: '0.6rem', borderRadius: '8px', border: '1px solid #E6ECE8' }}
                  placeholder="Set login password (min 6 chars)"
                />
              </div>

              <div style={{ display: 'grid', gridTemplateColumns: '1fr 1fr', gap: '1rem' }}>
                <div>
                  <label style={{ display: 'block', fontSize: '0.8rem', fontWeight: 700, color: '#1C2A24', marginBottom: '0.3rem' }}>Phone Number</label>
                  <input
                    type="text"
                    value={adminForm.phone}
                    onChange={(e) => setAdminForm({ ...adminForm, phone: e.target.value })}
                    style={{ width: '100%', padding: '0.6rem', borderRadius: '8px', border: '1px solid #E6ECE8' }}
                    placeholder="+923001234567"
                  />
                </div>

                <div>
                  <label style={{ display: 'block', fontSize: '0.8rem', fontWeight: 700, color: '#1C2A24', marginBottom: '0.3rem' }}>City</label>
                  <input
                    type="text"
                    value={adminForm.city}
                    onChange={(e) => setAdminForm({ ...adminForm, city: e.target.value })}
                    style={{ width: '100%', padding: '0.6rem', borderRadius: '8px', border: '1px solid #E6ECE8' }}
                    placeholder="Faisalabad"
                  />
                </div>
              </div>

              <div style={{ display: 'flex', justifyContent: 'flex-end', gap: '0.75rem', marginTop: '1rem' }}>
                <button type="button" onClick={() => setAddAdminModal(false)} style={{ padding: '0.6rem 1.2rem', borderRadius: '8px', border: '1px solid #E6ECE8', background: '#FFFFFF', fontWeight: 700, cursor: 'pointer' }}>
                  Cancel
                </button>
                <button type="submit" disabled={actionLoading} className="btn-primary" style={{ display: 'inline-flex', alignItems: 'center', gap: '0.4rem' }}>
                  <Save size={16} /> {actionLoading ? 'Creating Admin...' : 'Create Admin Account'}
                </button>
              </div>
            </form>
          </div>
        </div>
      )}

      {/* User Detail Drawer */}
      <DetailDrawer
        isOpen={drawerOpen}
        onClose={() => setDrawerOpen(false)}
        title={selectedUser?.full_name || 'User Profile'}
        subtitle={`Role: ${selectedUser?.role || 'No record in DB'} • Public ID: ${selectedUser?.public_id || 'N/A'}`}
      >
        {selectedUser && (
          <div style={{ display: 'flex', flexDirection: 'column', gap: '1.5rem' }}>
            {/* Identity Banner */}
            <div
              style={{
                padding: '1rem',
                borderRadius: '10px',
                background: selectedUser.match_status === 'MATCHED' ? '#E6F4EA' : '#FEF7E0',
                border: `1px solid ${selectedUser.match_status === 'MATCHED' ? '#CEEAD6' : '#FCE8E6'}`,
                display: 'flex',
                alignItems: 'center',
                gap: '0.75rem',
              }}
            >
              <Link2 size={20} color={selectedUser.match_status === 'MATCHED' ? '#137333' : '#B06000'} />
              <div>
                <div style={{ fontWeight: 700, fontSize: '0.88rem', color: '#1C2A24' }}>
                  {selectedUser.match_status === 'MATCHED'
                    ? 'Verified Identity Match'
                    : 'Unmatched Account (No Record in DB)'}
                </div>
                <div style={{ fontSize: '0.8rem', color: '#65756E', marginTop: '0.15rem' }}>
                  {selectedUser.match_status === 'MATCHED'
                    ? 'Firebase Authentication email matches PostgreSQL user profile.'
                    : 'Registered in Firebase Auth, but missing profile row in PostgreSQL database.'}
                </div>
              </div>
            </div>

            <div
              style={{
                padding: '1.25rem',
                background: '#FAFBFB',
                borderRadius: '12px',
                border: '1px solid #E6ECE8',
                display: 'flex',
                alignItems: 'center',
                justifyContent: 'space-between',
              }}
            >
              <div>
                <div style={{ fontSize: '0.78rem', color: '#65756E', fontWeight: 700 }}>Account Status</div>
                <div style={{ marginTop: '0.25rem' }}>
                  <StatusBadge status={selectedUser.is_active ? 'ACTIVE' : 'SUSPENDED'} />
                </div>
              </div>

              {selectedUser.public_id && (
                selectedUser.is_active ? (
                  <button
                    onClick={() =>
                      setConfirmModal({ open: true, user: selectedUser, action: 'suspend' })
                    }
                    style={{
                      padding: '0.55rem 1rem',
                      borderRadius: '8px',
                      background: '#FCE8E6',
                      color: '#C5221F',
                      fontWeight: 700,
                      border: '1px solid #FAD2CF',
                      cursor: 'pointer',
                      fontSize: '0.85rem',
                    }}
                  >
                    Suspend Account
                  </button>
                ) : (
                  <button
                    onClick={() =>
                      setConfirmModal({ open: true, user: selectedUser, action: 'activate' })
                    }
                    style={{
                      padding: '0.55rem 1rem',
                      borderRadius: '8px',
                      background: '#E6F4EA',
                      color: '#137333',
                      fontWeight: 700,
                      border: '1px solid #CEEAD6',
                      cursor: 'pointer',
                      fontSize: '0.85rem',
                    }}
                  >
                    Activate Account
                  </button>
                )
              )}
            </div>

            <div style={{ display: 'grid', gridTemplateColumns: '1fr 1fr', gap: '1rem' }}>
              <div>
                <div style={{ fontSize: '0.78rem', color: '#65756E', fontWeight: 700 }}>Email Address (Firebase Auth)</div>
                <div style={{ fontSize: '0.9rem', fontWeight: 600, color: '#1C2A24', marginTop: '0.2rem' }}>
                  {selectedUser.email}
                </div>
              </div>

              <div>
                <div style={{ fontSize: '0.78rem', color: '#65756E', fontWeight: 700 }}>Firebase UID</div>
                <div style={{ fontSize: '0.82rem', fontFamily: 'monospace', fontWeight: 600, color: '#1C2A24', marginTop: '0.2rem', wordBreak: 'break-all' }}>
                  {selectedUser.firebase_uid || 'N/A'}
                </div>
              </div>

              <div>
                <div style={{ fontSize: '0.78rem', color: '#65756E', fontWeight: 700 }}>PostgreSQL Public ID</div>
                <div style={{ fontSize: '0.82rem', fontFamily: 'monospace', fontWeight: 600, color: '#1C2A24', marginTop: '0.2rem', wordBreak: 'break-all' }}>
                  {selectedUser.public_id || 'Not created in DB'}
                </div>
              </div>

              <div>
                <div style={{ fontSize: '0.78rem', color: '#65756E', fontWeight: 700 }}>Phone Number</div>
                <div style={{ fontSize: '0.9rem', fontWeight: 600, color: '#1C2A24', marginTop: '0.2rem' }}>
                  {selectedUser.phone || 'No record in DB'}
                </div>
              </div>

              <div>
                <div style={{ fontSize: '0.78rem', color: '#65756E', fontWeight: 700 }}>Location (PostgreSQL)</div>
                <div style={{ fontSize: '0.9rem', fontWeight: 600, color: '#1C2A24', marginTop: '0.2rem' }}>
                  {[selectedUser.city, selectedUser.district, selectedUser.province, selectedUser.country]
                    .filter((x) => x && x !== 'No record in DB')
                    .join(', ') || (selectedUser.city || 'No record in DB')}
                </div>
              </div>

              <div>
                <div style={{ fontSize: '0.78rem', color: '#65756E', fontWeight: 700 }}>Date Joined</div>
                <div style={{ fontSize: '0.9rem', fontWeight: 600, color: '#1C2A24', marginTop: '0.2rem' }}>
                  {selectedUser.date_joined ? new Date(selectedUser.date_joined).toLocaleString() : 'N/A'}
                </div>
              </div>
            </div>
          </div>
        )}
      </DetailDrawer>

      {/* Confirmation Modal for Suspend/Activate */}
      <ConfirmDialog
        isOpen={confirmModal.open}
        onClose={() => setConfirmModal({ open: false, user: null, action: null })}
        onConfirm={handleToggleState}
        title={confirmModal.action === 'suspend' ? 'Suspend User Account' : 'Activate User Account'}
        message={`Are you sure you want to ${confirmModal.action} the account for ${confirmModal.user?.full_name || 'this user'} (${confirmModal.user?.email})?`}
        confirmText={confirmModal.action === 'suspend' ? 'Suspend Account' : 'Activate Account'}
        confirmColor={confirmModal.action === 'suspend' ? '#C5221F' : '#1B3B2B'}
        loading={actionLoading}
      />
    </div>
  );
};

export default Users;


