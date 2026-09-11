import React from 'react';

const StatCard = ({ title, value, subtitle, icon: Icon, color = '#1B3B2B', trend, trendText }) => {
  return (
    <div
      style={{
        background: '#FFFFFF',
        borderRadius: '16px',
        padding: '1.25rem 1.5rem',
        border: '1px solid #E6ECE8',
        boxShadow: '0 4px 20px rgba(0,0,0,0.02)',
        display: 'flex',
        flexDirection: 'column',
        justifyContent: 'space-between',
        transition: 'transform 0.2s ease, box-shadow 0.2s ease',
      }}
    >
      <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', marginBottom: '0.75rem' }}>
        <span style={{ fontSize: '0.85rem', fontWeight: 600, color: '#65756E' }}>{title}</span>
        {Icon && (
          <div
            style={{
              width: '40px',
              height: '40px',
              borderRadius: '12px',
              background: `${color}15`,
              color: color,
              display: 'flex',
              alignItems: 'center',
              justifyContent: 'center',
            }}
          >
            <Icon size={20} />
          </div>
        )}
      </div>

      <div>
        <div style={{ fontSize: '1.75rem', fontWeight: 800, color: '#1C2A24', letterSpacing: '-0.02em' }}>
          {value !== undefined && value !== null ? value : '-'}
        </div>
        {subtitle && (
          <div style={{ fontSize: '0.78rem', color: '#889890', marginTop: '0.2rem', display: 'flex', alignItems: 'center', gap: '0.4rem' }}>
            {trend && (
              <span
                style={{
                  fontWeight: 700,
                  color: trend === 'up' ? '#137333' : trend === 'down' ? '#C5221F' : '#5F6368',
                }}
              >
                {trendText}
              </span>
            )}
            <span>{subtitle}</span>
          </div>
        )}
      </div>
    </div>
  );
};

export default StatCard;
