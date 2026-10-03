import React, { useState, useEffect } from 'react';
import { Sprout, MapPin, Calendar, Activity, Eye } from 'lucide-react';
import DataTable from '../components/DataTable';
import StatusBadge from '../components/StatusBadge';
import DetailDrawer from '../components/DetailDrawer';
import { farmApi, cropApi } from '../api';

const FarmsCrops = () => {
  const [activeTab, setActiveTab] = useState('farms'); // 'farms' | 'crops'
  const [farms, setFarms] = useState([]);
  const [crops, setCrops] = useState([]);
  const [loadError, setLoadError] = useState('');
  const [loading, setLoading] = useState(true);
  const [selectedItem, setSelectedItem] = useState(null);
  const [drawerOpen, setDrawerOpen] = useState(false);

  const fetchFarms = async () => {
    setLoading(true);
    setLoadError('');
    try {
      const data = await farmApi.getFarms();
      setFarms(Array.isArray(data) ? data : data.results || []);
    } catch (err) {
      console.error('Error fetching farms:', err);
      setLoadError('Unable to load records. Use Refresh to retry.');
    } finally {
      setLoading(false);
    }
  };

  const fetchCrops = async () => {
    setLoading(true);
    setLoadError('');
    try {
      const data = await cropApi.getCrops();
      setCrops(Array.isArray(data) ? data : data.results || []);
    } catch (err) {
      console.error('Error fetching crops:', err);
      setLoadError('Unable to load records. Use Refresh to retry.');
    } finally {
      setLoading(false);
    }
  };

  useEffect(() => {
    if (activeTab === 'farms') fetchFarms();
    else fetchCrops();
  }, [activeTab]);

  const farmColumns = [
    {
      title: 'Farm Name',
      key: 'name',
      render: (val, row) => (
        <div>
          <div style={{ fontWeight: 700, color: '#1C2A24' }}>{val || 'Unnamed Farm'}</div>
          <div style={{ fontSize: '0.78rem', color: '#65756E' }}>ID: {row.public_id?.substring(0, 8)}...</div>
        </div>
      ),
    },
    {
      title: 'Owner',
      key: 'owner',
      render: (val) => (
        <span style={{ fontWeight: 600 }}>{val?.full_name || val?.email || 'Unknown Owner'}</span>
      ),
    },
    {
      title: 'Area',
      key: 'area',
      render: (val, row) => (
        <span style={{ fontWeight: 700, color: '#1B3B2B' }}>
          {val ? `${val} ${row.area_unit || 'Acres'}` : 'N/A'}
        </span>
      ),
    },
    {
      title: 'Location',
      key: 'city',
      render: (_, row) => (
        <span style={{ fontSize: '0.82rem', color: '#65756E' }}>
          {[row.city, row.district, row.province].filter(Boolean).join(', ') || 'N/A'}
        </span>
      ),
    },
    {
      title: 'Created Date',
      key: 'created_at',
      render: (val) => (
        <span style={{ fontSize: '0.82rem', color: '#65756E' }}>
          {val ? new Date(val).toLocaleDateString() : '-'}
        </span>
      ),
    },
    {
      title: 'Actions',
      key: 'actions',
      sortable: false,
      render: (_, row) => (
        <button
          onClick={() => {
            setSelectedItem(row);
            setDrawerOpen(true);
          }}
          style={{
            padding: '0.4rem 0.75rem',
            borderRadius: '8px',
            border: '1px solid #E6ECE8',
            background: '#FFFFFF',
            color: '#1B3B2B',
            fontWeight: 700,
            fontSize: '0.8rem',
            cursor: 'pointer',
            display: 'inline-flex',
            alignItems: 'center',
            gap: '0.35rem',
          }}
        >
          <Eye size={14} /> Details
        </button>
      ),
    },
  ];

  const cropColumns = [
    {
      title: 'Crop Type & Variety',
      key: 'crop_type',
      render: (val, row) => (
        <div>
          <div style={{ fontWeight: 700, color: '#1C2A24' }}>{val || 'Unknown Crop'}</div>
          <div style={{ fontSize: '0.78rem', color: '#65756E' }}>Variety: {row.variety || 'Standard'}</div>
        </div>
      ),
    },
    {
      title: 'Associated Farm',
      key: 'farm',
      render: (val) => (
        <span style={{ fontWeight: 600, color: '#1C2A24' }}>{val?.name || 'Unlinked Farm'}</span>
      ),
    },
    {
      title: 'Area',
      key: 'area',
      render: (val) => (val ? `${val} Acres` : '-'),
    },
    {
      title: 'Sowing Date',
      key: 'sowing_date',
      render: (val) => (val ? new Date(val).toLocaleDateString() : '-'),
    },
    {
      title: 'Harvest Date',
      key: 'expected_harvest_date',
      render: (val) => (val ? new Date(val).toLocaleDateString() : '-'),
    },
    {
      title: 'Status',
      key: 'status',
      render: (val) => <StatusBadge status={val} />,
    },
  ];

  return (
    <div style={{ display: 'flex', flexDirection: 'column', gap: '1.5rem' }}>
      <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center' }}>
        <div>
          <h2 style={{ fontSize: '1.5rem', fontWeight: 800, color: '#1C2A24', margin: 0 }}>
            Agricultural Management
          </h2>
          <p style={{ fontSize: '0.88rem', color: '#65756E', margin: '0.2rem 0 0 0' }}>
            Monitor registered farms, active crop cultivation cycles, and health reports.
          </p>
        </div>

        {/* Tab Switcher */}
        <div style={{ display: 'flex', background: '#EAEFEA', padding: '0.25rem', borderRadius: '10px' }}>
          <button
            onClick={() => setActiveTab('farms')}
            style={{
              padding: '0.55rem 1rem',
              borderRadius: '8px',
              fontWeight: 700,
              fontSize: '0.85rem',
              border: 'none',
              cursor: 'pointer',
              background: activeTab === 'farms' ? '#FFFFFF' : 'transparent',
              color: activeTab === 'farms' ? '#1C2A24' : '#65756E',
              boxShadow: activeTab === 'farms' ? '0 2px 8px rgba(0,0,0,0.05)' : 'none',
            }}
          >
            Registered Farms ({farms.length})
          </button>
          <button
            onClick={() => setActiveTab('crops')}
            style={{
              padding: '0.55rem 1rem',
              borderRadius: '8px',
              fontWeight: 700,
              fontSize: '0.85rem',
              border: 'none',
              cursor: 'pointer',
              background: activeTab === 'crops' ? '#FFFFFF' : 'transparent',
              color: activeTab === 'crops' ? '#1C2A24' : '#65756E',
              boxShadow: activeTab === 'crops' ? '0 2px 8px rgba(0,0,0,0.05)' : 'none',
            }}
          >
            Active Crops ({crops.length})
          </button>
        </div>
      </div>

      {activeTab === 'farms' ? (
        <DataTable error={loadError}
          columns={farmColumns}
          data={farms}
          loading={loading}
          onRefresh={fetchFarms}
          searchPlaceholder="Search farms by name, city, district..."
        />
      ) : (
        <DataTable error={loadError}
          columns={cropColumns}
          data={crops}
          loading={loading}
          onRefresh={fetchCrops}
          searchPlaceholder="Search crops by type, variety..."
          filters={[
            {
              key: 'status',
              label: 'Status',
              options: [
                { value: 'ACTIVE', label: 'Active' },
                { value: 'HARVESTED', label: 'Harvested' },
                { value: 'FAILED', label: 'Failed' },
              ],
            },
          ]}
        />
      )}

      {/* Farm Detail Drawer */}
      <DetailDrawer
        isOpen={drawerOpen}
        onClose={() => setDrawerOpen(false)}
        title={selectedItem?.name || 'Farm Details'}
        subtitle={`Owner: ${selectedItem?.owner?.full_name || 'N/A'}`}
      >
        {selectedItem && (
          <div style={{ display: 'flex', flexDirection: 'column', gap: '1.25rem' }}>
            <div style={{ display: 'grid', gridTemplateColumns: '1fr 1fr', gap: '1rem' }}>
              <div>
                <div style={{ fontSize: '0.78rem', color: '#65756E', fontWeight: 700 }}>Total Area</div>
                <div style={{ fontSize: '0.9rem', fontWeight: 700, color: '#1B3B2B', marginTop: '0.2rem' }}>
                  {selectedItem.area} {selectedItem.area_unit}
                </div>
              </div>
              <div>
                <div style={{ fontSize: '0.78rem', color: '#65756E', fontWeight: 700 }}>Location</div>
                <div style={{ fontSize: '0.9rem', fontWeight: 600, color: '#1C2A24', marginTop: '0.2rem' }}>
                  {[selectedItem.city, selectedItem.district, selectedItem.province].filter(Boolean).join(', ')}
                </div>
              </div>
            </div>

            <div>
              <div style={{ fontSize: '0.78rem', color: '#65756E', fontWeight: 700, marginBottom: '0.4rem' }}>
                Geographic Boundary JSON Data
              </div>
              <pre
                style={{
                  background: '#F8FAF9',
                  padding: '0.75rem',
                  borderRadius: '8px',
                  fontSize: '0.78rem',
                  border: '1px solid #E6ECE8',
                  overflowX: 'auto',
                }}
              >
                {JSON.stringify(selectedItem.boundary_data || { latitude: selectedItem.latitude, longitude: selectedItem.longitude }, null, 2)}
              </pre>
            </div>
          </div>
        )}
      </DetailDrawer>
    </div>
  );
};

export default FarmsCrops;
