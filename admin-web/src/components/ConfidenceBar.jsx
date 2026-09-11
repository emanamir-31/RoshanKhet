import React from 'react';

const ConfidenceBar = ({ confidence }) => {
  if (confidence === null || confidence === undefined) {
    return <span style={{ color: '#9AA0A6', fontSize: '0.8rem' }}>N/A</span>;
  }

  const numVal = parseFloat(confidence);
  // Support both 0-1 and 0-100 values
  const percentage = numVal <= 1 ? Math.round(numVal * 100) : Math.round(numVal);

  let barColor = '#34A853'; // High (>80%) - Green
  let labelColor = '#137333';
  if (percentage < 50) {
    barColor = '#EA4335'; // Low (<50%) - Red
    labelColor = '#C5221F';
  } else if (percentage < 80) {
    barColor = '#FBBC04'; // Medium (50-80%) - Yellow
    labelColor = '#B06000';
  }

  return (
    <div style={{ display: 'flex', alignItems: 'center', gap: '0.6rem', width: '120px' }}>
      <div
        style={{
          flex: 1,
          height: '8px',
          backgroundColor: '#F1F3F4',
          borderRadius: '4px',
          overflow: 'hidden',
        }}
      >
        <div
          style={{
            width: `${Math.min(100, Math.max(0, percentage))}%`,
            height: '100%',
            backgroundColor: barColor,
            borderRadius: '4px',
            transition: 'width 0.3s ease',
          }}
        />
      </div>
      <span style={{ fontSize: '0.78rem', fontWeight: 700, color: labelColor, minWidth: '35px' }}>
        {percentage}%
      </span>
    </div>
  );
};

export default ConfidenceBar;
