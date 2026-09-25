import React from 'react';

const statusStyles = {
  // Account Statuses
  ACTIVE: { bg: '#E6F4EA', color: '#137333', border: '#CEEAD6', label: 'Active' },
  SUSPENDED: { bg: '#FCE8E6', color: '#C5221F', border: '#FAD2CF', label: 'Suspended' },
  INACTIVE: { bg: '#F1F3F4', color: '#5F6368', border: '#E8EAED', label: 'Inactive' },
  VERIFIED: { bg: '#E8F0FE', color: '#1A73E8', border: '#D2E3FC', label: 'Verified' },
  UNVERIFIED: { bg: '#FEF7E0', color: '#B06000', border: '#FCE8E6', label: 'Unverified' },

  // Listing / Moderation Statuses
  PENDING: { bg: '#FEF7E0', color: '#B06000', border: '#FEEFC3', label: 'Pending' },
  PENDING_APPROVAL: { bg: '#FEF7E0', color: '#B06000', border: '#FEEFC3', label: 'Pending Approval' },
  APPROVED: { bg: '#E6F4EA', color: '#137333', border: '#CEEAD6', label: 'Approved' },
  REJECTED: { bg: '#FCE8E6', color: '#C5221F', border: '#FAD2CF', label: 'Rejected' },
  SOLD: { bg: '#E8F0FE', color: '#1A73E8', border: '#D2E3FC', label: 'Sold' },

  // Order & Payment Statuses
  PLACED: { bg: '#E8F0FE', color: '#1A73E8', border: '#D2E3FC', label: 'Placed' },
  CONFIRMED: { bg: '#E6F4EA', color: '#137333', border: '#CEEAD6', label: 'Confirmed' },
  SHIPPED: { bg: '#F3E8FD', color: '#7B1FA2', border: '#E9D5FF', label: 'Shipped' },
  DELIVERED: { bg: '#E6F4EA', color: '#137333', border: '#CEEAD6', label: 'Delivered' },
  CANCELLED: { bg: '#FCE8E6', color: '#C5221F', border: '#FAD2CF', label: 'Cancelled' },
  SUCCESS: { bg: '#E6F4EA', color: '#137333', border: '#CEEAD6', label: 'Successful' },
  FAILED: { bg: '#FCE8E6', color: '#C5221F', border: '#FAD2CF', label: 'Failed' },

  // Report & Feedback Statuses
  OPEN: { bg: '#FEF7E0', color: '#B06000', border: '#FEEFC3', label: 'Open' },
  UNDER_REVIEW: { bg: '#F3E8FD', color: '#7B1FA2', border: '#E9D5FF', label: 'Under Review' },
  RESOLVED: { bg: '#E6F4EA', color: '#137333', border: '#CEEAD6', label: 'Resolved' },

  // Severity / Risk
  HIGH: { bg: '#FCE8E6', color: '#C5221F', border: '#FAD2CF', label: 'High Risk' },
  MEDIUM: { bg: '#FEF7E0', color: '#B06000', border: '#FEEFC3', label: 'Medium Risk' },
  LOW: { bg: '#E6F4EA', color: '#137333', border: '#CEEAD6', label: 'Low Risk' },
};

const StatusBadge = ({ status, customLabel }) => {
  const normalized = (status || '').toUpperCase();
  const config = statusStyles[normalized] || {
    bg: '#F1F3F4',
    color: '#3C4043',
    border: '#E8EAED',
    label: status || 'Unknown',
  };

  return (
    <span
      style={{
        display: 'inline-flex',
        alignItems: 'center',
        gap: '0.35rem',
        padding: '0.2rem 0.6rem',
        borderRadius: '99px',
        fontSize: '0.75rem',
        fontWeight: 700,
        backgroundColor: config.bg,
        color: config.color,
        border: `1px solid ${config.border}`,
        whiteSpace: 'nowrap',
      }}
    >
      <span
        style={{
          width: '6px',
          height: '6px',
          borderRadius: '50%',
          backgroundColor: config.color,
        }}
      />
      {customLabel || config.label}
    </span>
  );
};

export default StatusBadge;
