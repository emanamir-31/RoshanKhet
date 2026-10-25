import React from 'react';
import { act, fireEvent, render, screen, waitFor } from '@testing-library/react';
import { beforeEach, describe, expect, it, vi } from 'vitest';
import App from '../src/App';
import { authApi } from '../src/api';

const mocks = vi.hoisted(() => ({
  auth: { currentUser: null },
  authListener: null,
  signOut: vi.fn(),
  get: vi.fn(),
  post: vi.fn(),
  patch: vi.fn(),
  requestUse: vi.fn(),
  responseUse: vi.fn(),
}));

vi.mock('axios', () => ({
  default: {
    create: () => ({
      get: mocks.get,
      post: mocks.post,
      patch: mocks.patch,
      interceptors: {
        request: { use: mocks.requestUse },
        response: { use: mocks.responseUse },
      },
    }),
  },
}));

vi.mock('../src/firebase', () => ({
  auth: mocks.auth,
  signOut: mocks.signOut,
  onAuthStateChanged: (_auth, listener) => {
    mocks.authListener = listener;
    return vi.fn();
  },
}));

vi.mock('../src/components/MainLayout', () => ({
  default: ({ onLogout, children }) => (
    <div>
      <button onClick={onLogout}>Log out</button>
      {children}
    </div>
  ),
}));
vi.mock('../src/pages/Login', () => ({ default: () => <div>Admin login form</div> }));
vi.mock('../src/pages/Dashboard', () => ({ default: () => <div>Protected dashboard</div> }));

describe('Admin Web authentication restoration', () => {
  beforeEach(() => {
    vi.clearAllMocks();
    mocks.authListener = null;
    mocks.auth.currentUser = null;
    localStorage.clear();
  });

  it('does not render protected content from a forged localStorage admin record', async () => {
    localStorage.setItem('admin_user', JSON.stringify({ role: 'SUPER_ADMIN' }));
    render(<App />);

    expect(screen.getByRole('status')).toHaveAttribute('aria-busy', 'true');
    expect(screen.queryByText('Protected dashboard')).not.toBeInTheDocument();
    await waitFor(() => expect(mocks.authListener).toBeTypeOf('function'));
    await act(async () => mocks.authListener(null));

    expect(await screen.findByText('Admin login form')).toBeInTheDocument();
    expect(screen.queryByText('Protected dashboard')).not.toBeInTheDocument();
    expect(localStorage.getItem('admin_user')).toBeNull();
  });

  it('restores a Firebase session only after the backend confirms an admin role', async () => {
    const firebaseUser = { getIdToken: vi.fn().mockResolvedValue('restored-id-token') };
    mocks.get.mockResolvedValue({ data: { role: 'ADMIN', email: 'admin@example.test' } });
    render(<App />);
    await waitFor(() => expect(mocks.authListener).toBeTypeOf('function'));

    await act(async () => mocks.authListener(firebaseUser));

    expect(await screen.findByText('Protected dashboard')).toBeInTheDocument();
    expect(mocks.get).toHaveBeenCalledWith('/accounts/me/');
    expect(localStorage.getItem('firebase_token')).toBe('restored-id-token');
  });

  it('does not restore protected content for an authenticated ordinary user', async () => {
    const firebaseUser = { getIdToken: vi.fn().mockResolvedValue('farmer-id-token') };
    mocks.get.mockResolvedValue({ data: { role: 'FARMER' } });
    render(<App />);
    await waitFor(() => expect(mocks.authListener).toBeTypeOf('function'));

    await act(async () => mocks.authListener(firebaseUser));

    expect(await screen.findByText('Admin login form')).toBeInTheDocument();
    expect(screen.queryByText('Protected dashboard')).not.toBeInTheDocument();
  });

  it('signs out Firebase and clears local tokens even if the backend logout request fails', async () => {
    const firebaseUser = { getIdToken: vi.fn().mockResolvedValue('admin-id-token') };
    mocks.get.mockResolvedValue({ data: { role: 'ADMIN' } });
    mocks.post.mockRejectedValue(new Error('backend unavailable'));
    mocks.signOut.mockResolvedValue();
    localStorage.setItem('firebase_token', 'admin-id-token');
    localStorage.setItem('admin_user', JSON.stringify({ role: 'ADMIN' }));
    render(<App />);
    await waitFor(() => expect(mocks.authListener).toBeTypeOf('function'));
    await act(async () => mocks.authListener(firebaseUser));
    expect(await screen.findByText('Protected dashboard')).toBeInTheDocument();

    fireEvent.click(screen.getByRole('button', { name: 'Log out' }));

    expect(await screen.findByText('Admin login form')).toBeInTheDocument();
    expect(mocks.signOut).toHaveBeenCalledWith(mocks.auth);
    expect(localStorage.getItem('firebase_token')).toBeNull();
    expect(localStorage.getItem('admin_user')).toBeNull();
  });
});

it('authApi.logout signs out Firebase and clears local state if its request rejects', async () => {
  localStorage.setItem('admin_token', 'legacy-token');
  localStorage.setItem('firebase_token', 'firebase-token');
  localStorage.setItem('admin_user', JSON.stringify({ role: 'ADMIN' }));
  mocks.post.mockRejectedValue(new Error('backend unavailable'));
  mocks.signOut.mockResolvedValue();

  await expect(authApi.logout()).rejects.toThrow('backend unavailable');

  expect(mocks.signOut).toHaveBeenCalledWith(mocks.auth);
  expect(localStorage.getItem('admin_token')).toBeNull();
  expect(localStorage.getItem('firebase_token')).toBeNull();
  expect(localStorage.getItem('admin_user')).toBeNull();
});
