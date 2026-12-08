const configuredApiBase = import.meta.env.VITE_API_BASE_URL?.trim();
export const API_BASE = configuredApiBase || (
  typeof window !== 'undefined' && window.location.hostname === 'localhost'
    ? 'http://localhost:8000/api'
    : '/api'
);

export const apiHostLabel = () => {
  try {
    return new URL(API_BASE, typeof window === 'undefined' ? 'http://localhost' : window.location.origin).host;
  } catch {
    return 'Invalid API address';
  }
};
