import React, { useState, useRef, useEffect } from 'react';
import { AlertTriangle, X } from 'lucide-react';

const ConfirmDialog = ({
  isOpen,
  onClose,
  onConfirm,
  title = 'Confirm Action',
  message = 'Are you sure you want to proceed with this action?',
  confirmText = 'Confirm',
  confirmColor = '#1B3B2B',
  requireReason = false,
  reasonPlaceholder = 'Please enter a reason...',
  loading = false,
}) => {
  const [reason, setReason] = useState('');

  const pending = useRef(false);
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState('');
  useEffect(() => { if (!isOpen) { setReason(''); setError(''); } }, [isOpen]);
  const locked = loading || busy;
  if (!isOpen) return null;

  const handleConfirm = async () => {
    if (pending.current || loading || (requireReason && !reason.trim())) return;
    pending.current = true;
    setBusy(true);
    setError('');
    try {
      await onConfirm(requireReason ? reason.trim() : undefined);
    } catch (err) {
      setError(err.message || 'Action failed. Please retry.');
    } finally {
      pending.current = false;
      setBusy(false);
    }
  };

  return (
    <div
      style={{
        position: 'fixed',
        inset: 0,
        backgroundColor: 'rgba(0,0,0,0.5)',
        backdropFilter: 'blur(3px)',
        zIndex: 9999,
        display: 'flex',
        alignItems: 'center',
        justifyContent: 'center',
        padding: '1rem',
      }}
    >
      <div
        style={{
          background: '#FFFFFF',
          borderRadius: '20px',
          maxWidth: '480px',
          width: '100%',
          padding: '1.75rem',
          boxShadow: '0 20px 40px rgba(0,0,0,0.15)',
          position: 'relative',
        }}
      >
        <button
          aria-label="Close confirmation"
          onClick={onClose}
          disabled={locked}
          style={{
            position: 'absolute',
            top: '1.25rem',
            right: '1.25rem',
            background: '#F4F6F5',
            border: 'none',
            borderRadius: '50%',
            width: '32px',
            height: '32px',
            cursor: 'pointer',
            display: 'flex',
            alignItems: 'center',
            justifyContent: 'center',
            color: '#65756E',
          }}
        >
          <X size={18} />
        </button>

        <div style={{ display: 'flex', alignItems: 'center', gap: '0.8rem', marginBottom: '1rem' }}>
          <div
            style={{
              width: '44px',
              height: '44px',
              borderRadius: '12px',
              background: `${confirmColor}15`,
              color: confirmColor,
              display: 'flex',
              alignItems: 'center',
              justifyContent: 'center',
            }}
          >
            <AlertTriangle size={22} />
          </div>
          <div>
            <h3 style={{ fontSize: '1.2rem', fontWeight: 800, color: '#1C2A24', margin: 0 }}>{title}</h3>
          </div>
        </div>

        <p style={{ fontSize: '0.9rem', color: '#65756E', lineHeight: 1.5, marginBottom: '1.25rem' }}>
          {message}
        </p>

        {requireReason && (
          <div style={{ marginBottom: '1.25rem' }}>
            <label style={{ display: 'block', fontSize: '0.82rem', fontWeight: 700, color: '#1C2A24', marginBottom: '0.4rem' }}>
              Reason / Resolution Notes <span style={{ color: '#C5221F' }}>*</span>
            </label>
            <textarea
              aria-label="Reason"
              maxLength={2000}
              disabled={locked}
              required
              value={reason}
              onChange={(e) => setReason(e.target.value)}
              placeholder={reasonPlaceholder}
              rows={3}
              style={{
                width: '100%',
                padding: '0.75rem',
                borderRadius: '10px',
                border: '1px solid #E6ECE8',
                outline: 'none',
                fontSize: '0.88rem',
                resize: 'vertical',
                fontFamily: 'inherit',
              }}
            />
          </div>
        )}

        {error && <p role="alert">{error}</p>}
        <div style={{ display: 'flex', gap: '0.75rem', justifyContent: 'flex-end' }}>
          <button
            type="button"
            onClick={onClose}
          disabled={locked}
            style={{
              padding: '0.65rem 1.25rem',
              borderRadius: '10px',
              background: '#F4F6F5',
              color: '#65756E',
              fontWeight: 700,
              border: 'none',
              cursor: 'pointer',
              fontSize: '0.88rem',
            }}
          >
            Cancel
          </button>
          <button
            type="button"
            disabled={locked || (requireReason && !reason.trim())}
            onClick={handleConfirm}
            style={{
              padding: '0.65rem 1.25rem',
              borderRadius: '10px',
              background: confirmColor,
              color: '#FFFFFF',
              fontWeight: 700,
              border: 'none',
              cursor: locked || (requireReason && !reason.trim()) ? 'not-allowed' : 'pointer',
              opacity: locked || (requireReason && !reason.trim()) ? 0.6 : 1,
              fontSize: '0.88rem',
            }}
          >
            {locked ? 'Processing...' : confirmText}
          </button>
        </div>
      </div>
    </div>
  );
};

export default ConfirmDialog;
