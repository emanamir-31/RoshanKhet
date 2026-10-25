import React, { useState, useRef } from 'react';
import { Settings as SettingsIcon, Save, Database, ShieldCheck, CheckCircle2, AlertCircle, Lock, Key } from 'lucide-react';
import { authApi } from '../api';
import { auth } from '../firebase';
import { updatePassword, EmailAuthProvider, reauthenticateWithCredential } from 'firebase/auth';

const Settings = ({ user, onUpdateUser }) => {
  const [saved, setSaved] = useState(false);
  const [loading, setLoading] = useState(false);
  const [error, setError] = useState('');
  const [fullName, setFullName] = useState(user?.full_name || 'Admin User');
  const [email] = useState(user?.email || 'admin@roshankhet.com');
  const [dbProvider] = useState('PostgreSQL (127.0.0.1:5432 / roshan_khet)');

  // Password change state
  const [currentPassword, setCurrentPassword] = useState('');
  const [newPassword, setNewPassword] = useState('');
  const [confirmPassword, setConfirmPassword] = useState('');
  const [pwdLoading, setPwdLoading] = useState(false);
  const [pwdSuccess, setPwdSuccess] = useState('');
  const [pwdError, setPwdError] = useState('');

  const handleSaveLock = useRef(false);
  const handleSave = async (e) => {
    e.preventDefault();
    setError('');
    if (!fullName.trim() || fullName.trim().length > 150) { setError('Enter a name between 1 and 150 characters.'); return; }
    if (handleSaveLock.current) return;
    handleSaveLock.current = true;
    setLoading(true);
    try {
      const updatedUser = await authApi.updateMe({ full_name: fullName.trim() });
      setSaved(true);
      if (onUpdateUser) {
        onUpdateUser(updatedUser);
      }
      setTimeout(() => setSaved(false), 3000);
    } catch (err) {
      console.error('Error updating profile:', err);
      setError(err.response?.data?.detail || 'Failed to update name in database.');
    } finally {
      handleSaveLock.current = false;
      setLoading(false);
    }
  };

  const handleChangePasswordLock = useRef(false);
  const handleChangePassword = async (e) => {
    e.preventDefault();
    setPwdError('');
    setPwdSuccess('');

    if (!newPassword || newPassword.length < 6) {
      setPwdError('New password must be at least 6 characters long.');
      return;
    }
    if (newPassword !== confirmPassword) {
      setPwdError('New password and confirmation do not match.');
      return;
    }

    if (handleChangePasswordLock.current) return;
    handleChangePasswordLock.current = true;
    setPwdLoading(true);
    try {
      // 1. Try Firebase Auth Client SDK first
      if (auth.currentUser) {
        if (currentPassword) {
          const cred = EmailAuthProvider.credential(auth.currentUser.email, currentPassword);
          await reauthenticateWithCredential(auth.currentUser, cred);
        }
        await updatePassword(auth.currentUser, newPassword);
      } else {
        // 2. Backend Firebase Admin SDK fallback
        await authApi.changePassword(newPassword);
      }

      setPwdSuccess('Password changed successfully in Firebase Authentication!');
      setCurrentPassword('');
      setNewPassword('');
      setConfirmPassword('');
      setTimeout(() => setPwdSuccess(''), 4000);
    } catch (err) {
      console.error('Error changing password:', err);
      if (err.code === 'auth/wrong-password' || err.code === 'auth/invalid-credential') {
        setPwdError('Incorrect current password.');
      } else if (err.code === 'auth/requires-recent-login') {
        // Fallback to backend API
        try {
          await authApi.changePassword(newPassword);
          setPwdSuccess('Password changed successfully in Firebase Authentication!');
          setCurrentPassword('');
          setNewPassword('');
          setConfirmPassword('');
          setTimeout(() => setPwdSuccess(''), 4000);
          return;
        } catch (bErr) {
          setPwdError(bErr.response?.data?.detail || 'Failed to update password. Please re-login.');
        }
      } else {
        setPwdError(err.response?.data?.detail || err.message || 'Failed to change password.');
      }
    } finally {
      handleChangePasswordLock.current = false;
      setPwdLoading(false);
    }
  };

  return (
    <div style={{ display: 'flex', flexDirection: 'column', gap: '1.5rem' }} className="animate-fade-in">
      <div>
        <h2 style={{ fontSize: '1.35rem', fontWeight: 800, color: '#1C2A24' }}>System & Admin Settings</h2>
        <p style={{ fontSize: '0.85rem', color: '#65756E', marginTop: '0.2rem' }}>
          Configure admin profile, security parameters, and Firebase Authentication settings
        </p>
      </div>

      {saved && (
        <div style={{ background: '#D1FAE5', color: '#065F46', padding: '0.85rem 1.25rem', borderRadius: '12px', fontWeight: 700, display: 'flex', alignItems: 'center', gap: '0.5rem' }}>
          <CheckCircle2 size={20} /> Profile updated successfully!
        </div>
      )}

      {error && (
        <div style={{ background: '#FEE2E2', color: '#B91C1C', padding: '0.85rem 1.25rem', borderRadius: '12px', fontWeight: 700, display: 'flex', alignItems: 'center', gap: '0.5rem' }}>
          <AlertCircle size={20} /> {error}
        </div>
      )}

      <div style={{ display: 'grid', gridTemplateColumns: 'repeat(auto-fit, minmax(320px, 1fr))', gap: '1.5rem' }}>
        {/* Profile Settings Card */}
        <div className="admin-card" style={{ background: '#FFFFFF', padding: '1.75rem', borderRadius: '16px', border: '1px solid #E6ECE8' }}>
          <div style={{ display: 'flex', alignItems: 'center', gap: '0.5rem', marginBottom: '1.25rem' }}>
            <ShieldCheck size={20} color="#166534" />
            <h3 style={{ fontSize: '1.1rem', fontWeight: 800, color: '#1C2A24', margin: 0 }}>Admin Profile Details</h3>
          </div>

          <form onSubmit={handleSave} style={{ display: 'flex', flexDirection: 'column', gap: '1.25rem' }}>
            <div>
              <label style={{ display: 'block', fontSize: '0.85rem', fontWeight: 700, color: '#1C2A24', marginBottom: '0.35rem' }}>
                Full Name
              </label>
              <input
                type="text"
                required
                maxLength={150}
                value={fullName}
                onChange={(e) => setFullName(e.target.value)}
                style={{ width: '100%', padding: '0.65rem', borderRadius: '10px', border: '1px solid #E6ECE8', outline: 'none' }}
              />
            </div>

            <div>
              <label style={{ display: 'block', fontSize: '0.85rem', fontWeight: 700, color: '#1C2A24', marginBottom: '0.35rem' }}>
                Admin Email (Firebase Identity)
              </label>
              <input
                type="email"
                disabled
                value={email}
                style={{ width: '100%', padding: '0.65rem', borderRadius: '10px', border: '1px solid #E6ECE8', background: '#F4F6F5', color: '#65756E' }}
              />
            </div>

            <div>
              <label style={{ display: 'block', fontSize: '0.85rem', fontWeight: 700, color: '#1C2A24', marginBottom: '0.35rem' }}>
                Database Connection
              </label>
              <input
                type="text"
                disabled
                value={dbProvider}
                style={{ width: '100%', padding: '0.65rem', borderRadius: '10px', border: '1px solid #E6ECE8', background: '#F4F6F5', color: '#65756E' }}
              />
            </div>

            <button type="submit" disabled={loading} className="btn-primary" style={{ alignSelf: 'flex-start', marginTop: '0.5rem' }}>
              <Save size={16} /> {loading ? 'Saving...' : 'Save Profile'}
            </button>
          </form>
        </div>

        {/* Change Password Card */}
        <div className="admin-card" style={{ background: '#FFFFFF', padding: '1.75rem', borderRadius: '16px', border: '1px solid #E6ECE8' }}>
          <div style={{ display: 'flex', alignItems: 'center', gap: '0.5rem', marginBottom: '1.25rem' }}>
            <Key size={20} color="#D97706" />
            <h3 style={{ fontSize: '1.1rem', fontWeight: 800, color: '#1C2A24', margin: 0 }}>Change Admin Password</h3>
          </div>

          <p style={{ fontSize: '0.82rem', color: '#65756E', marginBottom: '1.25rem', lineHeight: 1.5 }}>
            Passwords are managed exclusively by <strong>Firebase Authentication</strong>. Updating your password here will update your credentials across all Roshan Khet admin sessions.
          </p>

          {pwdSuccess && (
            <div style={{ background: '#D1FAE5', color: '#065F46', padding: '0.75rem 1rem', borderRadius: '10px', fontSize: '0.85rem', fontWeight: 700, marginBottom: '1rem' }}>
              <CheckCircle2 size={16} inline /> {pwdSuccess}
            </div>
          )}

          {pwdError && (
            <div style={{ background: '#FEE2E2', color: '#B91C1C', padding: '0.75rem 1rem', borderRadius: '10px', fontSize: '0.85rem', fontWeight: 700, marginBottom: '1rem' }}>
              <AlertCircle size={16} inline /> {pwdError}
            </div>
          )}

          <form onSubmit={handleChangePassword} style={{ display: 'flex', flexDirection: 'column', gap: '1.1rem' }}>
            <div>
              <label style={{ display: 'block', fontSize: '0.85rem', fontWeight: 700, color: '#1C2A24', marginBottom: '0.35rem' }}>
                Current Password (Optional if already signed in)
              </label>
              <input
                type="password"
                value={currentPassword}
                onChange={(e) => setCurrentPassword(e.target.value)}
                placeholder="••••••••"
                style={{ width: '100%', padding: '0.65rem', borderRadius: '10px', border: '1px solid #E6ECE8', outline: 'none' }}
              />
            </div>

            <div>
              <label style={{ display: 'block', fontSize: '0.85rem', fontWeight: 700, color: '#1C2A24', marginBottom: '0.35rem' }}>
                New Password (Min 6 characters)
              </label>
              <input
                type="password"
                required
                minLength={6}
                value={newPassword}
                onChange={(e) => setNewPassword(e.target.value)}
                placeholder="••••••••"
                style={{ width: '100%', padding: '0.65rem', borderRadius: '10px', border: '1px solid #E6ECE8', outline: 'none' }}
              />
            </div>

            <div>
              <label style={{ display: 'block', fontSize: '0.85rem', fontWeight: 700, color: '#1C2A24', marginBottom: '0.35rem' }}>
                Confirm New Password
              </label>
              <input
                type="password"
                required
                minLength={6}
                value={confirmPassword}
                onChange={(e) => setConfirmPassword(e.target.value)}
                placeholder="••••••••"
                style={{ width: '100%', padding: '0.65rem', borderRadius: '10px', border: '1px solid #E6ECE8', outline: 'none' }}
              />
            </div>

            <button
              type="submit"
              disabled={pwdLoading}
              style={{
                alignSelf: 'flex-start',
                background: '#D97706',
                color: '#FFFFFF',
                fontWeight: 800,
                fontSize: '0.88rem',
                padding: '0.65rem 1.25rem',
                borderRadius: '10px',
                border: 'none',
                cursor: 'pointer',
                display: 'inline-flex',
                alignItems: 'center',
                gap: '0.4rem',
                marginTop: '0.5rem',
              }}
            >
              <Lock size={16} /> {pwdLoading ? 'Updating Password...' : 'Update Password'}
            </button>
          </form>
        </div>
      </div>
    </div>
  );
};

export default Settings;
