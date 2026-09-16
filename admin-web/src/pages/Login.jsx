import React, { useState } from 'react';
import { Tractor, Lock, Mail, ShieldCheck, ArrowRight, Eye, EyeOff } from 'lucide-react';
import { authApi } from '../api';
import {
  auth,
  signInWithEmailAndPassword,
} from '../firebase';

const Login = ({ onLoginSuccess }) => {
  const [email, setEmail] = useState('admin@roshankhet.com');
  const [password, setPassword] = useState('Admin@123456');
  const [showPassword, setShowPassword] = useState(false);
  const [loading, setLoading] = useState(false);
  const [error, setError] = useState('');

  const handleSubmit = async (e) => {
    e.preventDefault();
    setError('');
    setLoading(true);

    try {
      // 1. Authenticate with Firebase Authentication Client SDK
      const userCredential = await signInWithEmailAndPassword(auth, email, password);
      const idToken = await userCredential.user.getIdToken();
      localStorage.setItem('firebase_token', idToken);

      // 2. Verify token with Django Backend & check PostgreSQL role / active status
      const res = await authApi.firebaseLogin(idToken);
      onLoginSuccess(res.user);
    } catch (err) {
      console.error('Firebase authentication failed:', err);
      localStorage.removeItem('firebase_token');
      if (err.response?.data?.detail) {
        setError(err.response.data.detail);
      } else if (err.code === 'auth/invalid-credential' || err.code === 'auth/wrong-password' || err.code === 'auth/user-not-found') {
        setError('Invalid Firebase email or password credentials.');
      } else {
        setError(err.message || 'Authentication failed. Please verify credentials.');
      }
    } finally {
      setLoading(false);
    }
  };

  return (
    <div
      style={{
        minHeight: '100vh',
        background: '#F8FAF9',
        display: 'flex',
        alignItems: 'center',
        justifyContent: 'center',
        padding: '2rem',
      }}
    >
      <div
        style={{
          maxWidth: '1000px',
          width: '100%',
          background: '#FFFFFF',
          borderRadius: '24px',
          boxShadow: '0 20px 50px rgba(0,0,0,0.06)',
          border: '1px solid #E6ECE8',
          overflow: 'hidden',
          display: 'grid',
          gridTemplateColumns: '1fr 1fr',
        }}
        className="login-container"
      >
        {/* Left Side: Brand Visual Banner */}
        <div
          style={{
            background: 'linear-gradient(135deg, rgba(27, 59, 43, 0.92), rgba(38, 78, 58, 0.88)), url(/assets/signup-hero.jpg)',
            backgroundSize: 'cover',
            backgroundPosition: 'center',
            padding: '3.5rem 2.5rem',
            color: '#FFFFFF',
            display: 'flex',
            flexDirection: 'column',
            justifyContent: 'space-between',
          }}
        >
          {/* Logo */}
          <div style={{ display: 'flex', alignItems: 'center', gap: '0.75rem' }}>
            <div
              style={{
                width: '44px',
                height: '44px',
                borderRadius: '12px',
                background: '#F8D568',
                color: '#1B3B2B',
                display: 'flex',
                alignItems: 'center',
                justifyContent: 'center',
              }}
            >
              <Tractor size={24} />
            </div>
            <span style={{ fontSize: '1.5rem', fontWeight: 800, letterSpacing: '-0.02em' }}>
              Roshan Khet
            </span>
          </div>

          {/* Hero Tagline */}
          <div style={{ marginTop: '2rem' }}>
            <div style={{ display: 'inline-flex', alignItems: 'center', gap: '0.4rem', background: 'rgba(248, 213, 104, 0.2)', color: '#F8D568', padding: '0.3rem 0.75rem', borderRadius: '99px', fontSize: '0.8rem', fontWeight: 700, marginBottom: '1rem' }}>
              <ShieldCheck size={16} /> SuperAdmin Management Console
            </div>
            <h2 style={{ fontSize: '2rem', fontWeight: 800, lineHeight: 1.2, letterSpacing: '-0.02em', marginBottom: '1rem' }}>
              Empowering Agriculture Across Pakistan
            </h2>
            <p style={{ fontSize: '0.92rem', color: '#D0E1D8', lineHeight: 1.6 }}>
              Manage farmers, approve marketplace produce listings, monitor market trends, and oversee crop health in real-time.
            </p>
          </div>

          {/* Footer Badge */}
          <div style={{ fontSize: '0.8rem', color: '#A3C4B5', fontWeight: 600 }}>
            © 2026 Roshan Khet. All rights reserved.
          </div>
        </div>

        {/* Right Side: Login Form */}
        <div style={{ padding: '3.5rem 2.5rem', display: 'flex', flexDirection: 'column', justifyContent: 'center' }}>
          
          <h3 style={{ fontSize: '1.5rem', fontWeight: 800, color: '#1C2A24', marginBottom: '0.35rem' }}>
            Welcome Back
          </h3>
          <p style={{ fontSize: '0.85rem', color: '#65756E', marginBottom: '1.75rem' }}>
            Enter your credentials to access the Admin Console
          </p>

          {error && (
            <div style={{ background: '#FEE2E2', color: '#B91C1C', padding: '0.75rem 1rem', borderRadius: '10px', fontSize: '0.85rem', fontWeight: 600, marginBottom: '1.25rem' }}>
              {error}
            </div>
          )}

          <form onSubmit={handleSubmit} style={{ display: 'flex', flexDirection: 'column', gap: '1.1rem' }}>
            <div>
              <label style={{ display: 'block', fontSize: '0.82rem', fontWeight: 700, color: '#1C2A24', marginBottom: '0.35rem' }}>
                Email Address
              </label>
              <div style={{ position: 'relative' }}>
                <Mail size={18} style={{ position: 'absolute', left: '12px', top: '50%', transform: 'translateY(-50%)', color: '#94A39D' }} />
                <input
                  type="email"
                  required
                  value={email}
                  onChange={(e) => setEmail(e.target.value)}
                  placeholder="admin@roshankhet.com"
                  style={{
                    width: '100%',
                    padding: '0.65rem 1rem 0.65rem 2.5rem',
                    borderRadius: '10px',
                    border: '1px solid #E6ECE8',
                    outline: 'none',
                    fontSize: '0.9rem',
                  }}
                />
              </div>
            </div>

            <div>
              <label style={{ display: 'block', fontSize: '0.82rem', fontWeight: 700, color: '#1C2A24', marginBottom: '0.35rem' }}>
                Password
              </label>
              <div style={{ position: 'relative' }}>
                <Lock size={18} style={{ position: 'absolute', left: '12px', top: '50%', transform: 'translateY(-50%)', color: '#94A39D' }} />
                <input
                  type={showPassword ? 'text' : 'password'}
                  required
                  value={password}
                  onChange={(e) => setPassword(e.target.value)}
                  placeholder="••••••••"
                  style={{
                    width: '100%',
                    padding: '0.65rem 2.75rem 0.65rem 2.5rem',
                    borderRadius: '10px',
                    border: '1px solid #E6ECE8',
                    outline: 'none',
                    fontSize: '0.9rem',
                  }}
                />
                <button
                  type="button"
                  onClick={() => setShowPassword(!showPassword)}
                  style={{
                    position: 'absolute',
                    right: '12px',
                    top: '50%',
                    transform: 'translateY(-50%)',
                    background: 'none',
                    border: 'none',
                    padding: 0,
                    cursor: 'pointer',
                    color: '#94A39D',
                    display: 'flex',
                    alignItems: 'center',
                    justifyContent: 'center',
                  }}
                  title={showPassword ? 'Hide password' : 'Show password'}
                >
                  {showPassword ? <EyeOff size={18} /> : <Eye size={18} />}
                </button>
              </div>
            </div>

            <button
              type="submit"
              disabled={loading}
              style={{
                width: '100%',
                background: '#1B3B2B',
                color: '#FFFFFF',
                fontWeight: 800,
                fontSize: '0.95rem',
                padding: '0.8rem',
                borderRadius: '12px',
                display: 'flex',
                alignItems: 'center',
                justifyContent: 'center',
                gap: '0.5rem',
                marginTop: '0.5rem',
                transition: 'background 0.2s ease',
                cursor: loading ? 'not-allowed' : 'pointer',
              }}
            >
              {loading ? 'Authenticating...' : 'Sign In to Console'}
              {!loading && <ArrowRight size={18} />}
            </button>
          </form>

          {/* Super Admin Notice */}
          <div style={{ marginTop: '1.75rem', paddingTop: '1.25rem', borderTop: '1px solid #F0F4F2', textAlign: 'center' }}>
            <div style={{ fontSize: '0.8rem', color: '#65756E', display: 'inline-flex', alignItems: 'center', gap: '0.4rem' }}>
              <ShieldCheck size={16} color="#166534" /> Initial Super Admin: <strong>admin@roshankhet.com</strong>
            </div>
          </div>

        </div>
      </div>

      <style>{`
        @media (max-width: 768px) {
          .login-container {
            grid-template-columns: 1fr !important;
          }
        }
      `}</style>
    </div>
  );
};

export default Login;
