import React from 'react';
import { render, screen } from '@testing-library/react';
import { expect, test, vi } from 'vitest';
import { deleteApp } from 'firebase/app';
import App from '../src/App';
import app from '../src/firebase';

test('admin renders sign-in with the real Firebase SDK before any network call', async () => {
  localStorage.clear();
  const fetch = vi.spyOn(globalThis, 'fetch').mockRejectedValue(new Error('Unexpected startup network request'));
  const view = render(<App />);
  try {
    expect(await screen.findByRole('button', { name: 'Sign In to Console' })).toBeInTheDocument();
    expect(fetch).not.toHaveBeenCalled();
  } finally {
    view.unmount();
    fetch.mockRestore();
    await deleteApp(app);
  }
});
