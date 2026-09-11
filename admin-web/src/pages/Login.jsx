import React, { useState } from 'react';
import { Tractor, Lock, Mail, User, ShieldCheck, ArrowRight, CheckCircle2 } from 'lucide-react';
import { authApi } from '../api';
import { auth, googleProvider, signInWithPopup } from '../firebase';

const Login = ({ onLoginSuccess }) => {
  const [isSignup, setIsSignup] = useState(false);
  const [email, setEmail] = useState('admin@roshankhet.com');
  const [password, setPassword] = useState('Admin@123456');
  const [fullName, setFullName] = useState('');
  const [role, setRole] = useState('ADMIN');
  const [loading, setLoading] = useState(false);
  const [error, setError] = useState('');

  const handleGoogleSignIn = async () => {
    setError('');
    setLoading(true);
    try {
      const result = await signInWithPopup(auth, googleProvider);
      const idToken = await result.user.getIdToken();
      
      localStorage.setItem('firebase_token', idToken);
      const res = await authApi.firebaseLogin(idToken);
      onLoginSuccess(res.user);
    } catch (err) {
      console.error('Firebase Auth error:', err);
      localStorage.removeItem('firebase_token');
      if (err.response?.data?.detail) {
        setError(err.response.data.detail);
      } else {
        setError('Firebase sign-in failed or user lacks Admin/SuperAdmin role in database.');
      }
    } finally {
      setLoading(false);
    }
  };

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

        {/* Right Side: Login / Signup Form */}
        <div style={{ padding: '3.5rem 2.5rem', display: 'flex', flexDirection: 'column', justifyContent: 'center' }}>
          
          {/* Tab Selector */}
          <div style={{ display: 'flex', background: '#F4F6F5', padding: '0.35rem', borderRadius: '12px', marginBottom: '2rem' }}>
            <button
              onClick={() => setIsSignup(false)}
              style={{
                flex: 1,
                padding: '0.65rem',
                borderRadius: '9px',
                fontWeight: 700,
                fontSize: '0.88rem',
                color: !isSignup ? '#1C2A24' : '#65756E',
                background: !isSignup ? '#FFFFFF' : 'transparent',
                boxShadow: !isSignup ? '0 2px 8px rgba(0,0,0,0.05)' : 'none',
                transition: 'all 0.15s ease',
              }}
            >
              SuperAdmin Log In
            </button>
            <button
              onClick={() => setIsSignup(true)}
              style={{
                flex: 1,
                padding: '0.65rem',
                borderRadius: '9px',
                fontWeight: 700,
                fontSize: '0.88rem',
                color: isSignup ? '#1C2A24' : '#65756E',
                background: isSignup ? '#FFFFFF' : 'transparent',
                boxShadow: isSignup ? '0 2px 8px rgba(0,0,0,0.05)' : 'none',
                transition: 'all 0.15s ease',
              }}
            >
              Sign Up
            </button>
          </div>

          <h3 style={{ fontSize: '1.4rem', fontWeight: 800, color: '#1C2A24', marginBottom: '0.35rem' }}>
            {isSignup ? 'Create Admin Account' : 'Welcome Back'}
          </h3>
          <p style={{ fontSize: '0.85rem', color: '#65756E', marginBottom: '1.75rem' }}>
            {isSignup ? 'Register a new administrator for the portal' : 'Enter your credentials to access the Admin Console'}
          </p>

          {error && (
            <div style={{ background: '#FEE2E2', color: '#B91C1C', padding: '0.75rem 1rem', borderRadius: '10px', fontSize: '0.85rem', fontWeight: 600, marginBottom: '1.25rem' }}>
              {error}
            </div>
          )}

          <form onSubmit={handleSubmit} style={{ display: 'flex', flexDirection: 'column', gap: '1.1rem' }}>
            {isSignup && (
              <div>
                <label style={{ display: 'block', fontSize: '0.82rem', fontWeight: 700, color: '#1C2A24', marginBottom: '0.35rem' }}>
                  Full Name
                </label>
                <div style={{ position: 'relative' }}>
                  <User size={18} style={{ position: 'absolute', left: '12px', top: '50%', transform: 'translateY(-50%)', color: '#94A39D' }} />
                  <input
                    type="text"
                    required
                    value={fullName}
                    onChange={(e) => setFullName(e.target.value)}
                    placeholder="Ahmad Khan"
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
            )}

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
                  type="password"
                  required
                  value={password}
                  onChange={(e) => setPassword(e.target.value)}
                  placeholder="••••••••"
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
              }}
            >
              {loading ? 'Authenticating...' : isSignup ? 'Create Account & Enter' : 'Sign In to Console'}
              {!loading && <ArrowRight size={18} />}
            </button>

            <div style={{ margin: '0.8rem 0', display: 'flex', alignItems: 'center', gap: '0.5rem', color: '#94A39D', fontSize: '0.78rem', fontWeight: 700 }}>
              <div style={{ flex: 1, height: '1px', background: '#E6ECE8' }} />
              OR
              <div style={{ flex: 1, height: '1px', background: '#E6ECE8' }} />
            </div>

            <button
              type="button"
              onClick={handleGoogleSignIn}
              disabled={loading}
              style={{
                width: '100%',
                background: '#FFFFFF',
                color: '#1C2A24',
                border: '1px solid #E6ECE8',
                fontWeight: 700,
                fontSize: '0.88rem',
                padding: '0.7rem',
                borderRadius: '12px',
                display: 'flex',
                alignItems: 'center',
                justifyContent: 'center',
                gap: '0.6rem',
                cursor: 'pointer',
                boxShadow: '0 2px 5px rgba(0,0,0,0.03)',
              }}
            >
              <svg width="18" height="18" viewBox="0 0 24 24">
                <path fill="#4285F4" d="M22.56 12.25c0-.78-.07-1.53-.2-2.25H12v4.26h5.92c-.26 1.37-1.04 2.53-2.21 3.31v2.77h3.57c2.08-1.92 3.28-4.74 3.28-8.09z" />
                <path fill="#34A853" d="M12 23c2.97 0 5.46-.98 7.28-2.66l-3.57-2.77c-.98.66-2.23 1.06-3.71 1.06-2.86 0-5.29-1.93-6.16-4.53H2.18v2.84C3.99 20.53 7.7 23 12 23z" />
                <path fill="#FBBC05" d="M5.84 14.09c-.22-.66-.35-1.36-.35-2.09s.13-1.43.35-2.09V7.06H2.18C1.43 8.55 1 10.22 1 12s.43 3.45 1.18 4.94l2.85-2.22.81-.63z" />
                <path fill="#EA4335" d="M12 5.38c1.62 0 3.06.56 4.21 1.64l3.15-3.15C17.45 2.09 14.97 1 12 1 7.7 1 3.99 3.47 2.18 7.06l3.66 2.84c.87-2.6 3.3-4.52 6.16-4.52z" />
              </svg>
              Sign In with Google (Firebase)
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
