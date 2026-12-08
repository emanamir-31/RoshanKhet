import React, { useState, useEffect, useCallback, useRef } from 'react';
import { Stethoscope, CheckCircle, AlertCircle, Plus, Eye, Image as ImageIcon } from 'lucide-react';
import DataTable from '../components/DataTable';
import StatusBadge from '../components/StatusBadge';
import ConfidenceBar from '../components/ConfidenceBar';
import DetailDrawer from '../components/DetailDrawer';
import { diseaseApi } from '../api';

const DiseaseDetection = () => {
  const [activeTab, setActiveTab] = useState('scans'); // 'scans' | 'diseases'
  const [scans, setScans] = useState([]);
  const [diseases, setDiseases] = useState([]);
  const [loadError, setLoadError] = useState('');
  const [loading, setLoading] = useState(true);
  const [selectedScan, setSelectedScan] = useState(null);
  const [drawerOpen, setDrawerOpen] = useState(false);
  const scanRequest = useRef(0);

  const fetchScans = useCallback(async (quiet = false) => {
    const request = ++scanRequest.current;
    if (!quiet) setLoading(true);
    setLoadError('');
    try {
      const rows = [];
      let page = 1;
      while (true) {
        const data = await diseaseApi.getScans({page, page_size: 100});
        if (request !== scanRequest.current) return;
        rows.push(...(Array.isArray(data) ? data : data.results || []));
        if (Array.isArray(data) || !data.next) break;
        page += 1;
      }
      setScans([...new Map(rows.map(row => [row.public_id, row])).values()]);
    } catch (err) {
      if (request !== scanRequest.current) return;
      console.error('Error fetching disease scans:', err);
      setLoadError('Unable to load records. Use Refresh to retry.');
    } finally {
      if (request === scanRequest.current) setLoading(false);
    }
  }, []);

  const fetchDiseases = async () => {
    setLoading(true);
    setLoadError('');
    try {
      const data = await diseaseApi.getDiseases();
      setDiseases(Array.isArray(data) ? data : data.results || []);
    } catch (err) {
      console.error('Error fetching diseases:', err);
      setLoadError('Unable to load records. Use Refresh to retry.');
    } finally {
      setLoading(false);
    }
  };

  useEffect(() => {
    if (activeTab !== 'scans') {
      fetchDiseases();
      return;
    }
    fetchScans();
    const refreshVisible = () => {
      if (document.visibilityState !== 'hidden') fetchScans(true);
    };
    const timer = window.setInterval(refreshVisible, 30000);
    window.addEventListener('focus', refreshVisible);
    return () => {
      scanRequest.current += 1;
      window.clearInterval(timer);
      window.removeEventListener('focus', refreshVisible);
    };
  }, [activeTab, fetchScans]);

  const scanColumns = [
    {
      title: 'Scan Preview & ID',
      key: 'image',
      render: (val, row) => (
        <div style={{ display: 'flex', alignItems: 'center', gap: '0.75rem' }}>
          <div
            style={{
              width: '44px',
              height: '44px',
              borderRadius: '8px',
              overflow: 'hidden',
              background: '#F0F4F2',
              display: 'flex',
              alignItems: 'center',
              justifyContent: 'center',
              border: '1px solid #E6ECE8',
            }}
          >
            {val ? (
              <img src={val} alt="Scan" style={{ width: '100%', height: '100%', objectFit: 'cover' }} />
            ) : (
              <ImageIcon size={20} color="#94A39D" />
            )}
          </div>
          <div>
            <div style={{ fontWeight: 700, color: '#1C2A24' }}>
              {row.predicted_disease || row.prediction_label || 'Not classified'}
            </div>
            <div style={{ fontSize: '0.78rem', color: '#65756E' }}>
              Crop: {row.crop_detected || 'Not verified'}
            </div>
          </div>
        </div>
      ),
    },
    {
      title: 'AI Confidence',
      key: 'confidence',
      render: (val) => <ConfidenceBar confidence={val} />,
    },
    {
      title: 'Severity Risk',
      key: 'severity',
      render: (val) => <StatusBadge status={val || 'UNKNOWN'} customLabel={val ? undefined : 'Not assessed'} />,
    },
    {
      title: 'Validation',
      key: 'image_valid',
      render: (val, row) => {
        if (['ANALYSIS_PROCESSING', 'ANALYSIS_FAILED'].includes(row.rejection_code)) {
          return <div><StatusBadge status="UNVERIFIED" customLabel={row.rejection_code === 'ANALYSIS_PROCESSING' ? 'Analysis pending' : 'Analysis failed'} />
            <div style={{fontSize: '0.72rem', marginTop: '0.2rem'}}>{row.rejection_reason}</div></div>;
        }
        const uncertain = row.inference_status === 'UNCLASSIFIED';
        const status = val === false ? 'REJECTED' : uncertain || val !== true ? 'UNVERIFIED' : 'APPROVED';
        const label = val === false ? 'Invalid image' : uncertain ? 'Uncertain' : val === true ? 'Valid Image' : 'Unknown';
        return (
        <div>
          <StatusBadge status={status} customLabel={label} />
          {row.rejection_reason && (
            <div style={{ fontSize: '0.72rem', color: '#C5221F', marginTop: '0.2rem' }}>
              {row.rejection_reason}
            </div>
          )}
        </div>
      );
      },
    },
    {
      title: 'Model & Source',
      key: 'model_version',
      render: (val, row) => (
        <div style={{ fontSize: '0.8rem', color: '#65756E' }}>
          <div>Model: {val || 'Not loaded'}</div>
          <div>Source: {row.capture_source || 'Camera'}</div>
        </div>
      ),
    },
    {
      title: 'Scan Date',
      key: 'created_at',
      render: (val) => (val ? new Date(val).toLocaleString() : '-'),
    },
    {
      title: 'Actions',
      key: 'actions',
      sortable: false,
      render: (_, row) => (
        <button
          onClick={() => {
            setSelectedScan(row);
            setDrawerOpen(true);
          }}
          style={{
            padding: '0.4rem 0.75rem',
            borderRadius: '8px',
            border: '1px solid #E6ECE8',
            background: '#FFFFFF',
            color: '#1565C0',
            fontWeight: 700,
            fontSize: '0.8rem',
            cursor: 'pointer',
            display: 'inline-flex',
            alignItems: 'center',
            gap: '0.35rem',
          }}
        >
          <Eye size={14} /> Analysis
        </button>
      ),
    },
  ];

  const diseaseColumns = [
    {
      title: 'Disease Name',
      key: 'name',
      render: (val, row) => (
        <div>
          <div style={{ fontWeight: 700, color: '#1C2A24' }}>{val}</div>
          <div style={{ fontSize: '0.78rem', color: '#65756E' }}>Slug: {row.slug}</div>
        </div>
      ),
    },
    {
      title: 'Crop Type',
      key: 'crop_type',
      render: (val) => <span style={{ fontWeight: 700, color: '#1B3B2B' }}>{val || 'Wheat'}</span>,
    },
    {
      title: 'Symptoms Summary',
      key: 'symptoms',
      render: (val) => (
        <div style={{ fontSize: '0.82rem', color: '#65756E', maxWidth: '300px', overflow: 'hidden', textOverflow: 'ellipsis', whiteSpace: 'nowrap' }}>
          {val || 'No symptoms detailed.'}
        </div>
      ),
    },
    {
      title: 'Status',
      key: 'is_active',
      render: (val) => <StatusBadge status={val ? 'ACTIVE' : 'INACTIVE'} />,
    },
  ];

  return (
    <div style={{ display: 'flex', flexDirection: 'column', gap: '1.5rem' }}>
      <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center' }}>
        <div>
          <h2 style={{ fontSize: '1.5rem', fontWeight: 800, color: '#1C2A24', margin: 0 }}>
            AI Disease Detection & Knowledge Base
          </h2>
          <p style={{ fontSize: '0.88rem', color: '#65756E', margin: '0.2rem 0 0 0' }}>
            Monitor crop disease diagnoses, severity levels, confidence metrics, and knowledge recommendations.
          </p>
        </div>

        {/* Tab Switcher */}
        <div style={{ display: 'flex', background: '#EAEFEA', padding: '0.25rem', borderRadius: '10px' }}>
          <button
            onClick={() => setActiveTab('scans')}
            style={{
              padding: '0.55rem 1rem',
              borderRadius: '8px',
              fontWeight: 700,
              fontSize: '0.85rem',
              border: 'none',
              cursor: 'pointer',
              background: activeTab === 'scans' ? '#FFFFFF' : 'transparent',
              color: activeTab === 'scans' ? '#1C2A24' : '#65756E',
              boxShadow: activeTab === 'scans' ? '0 2px 8px rgba(0,0,0,0.05)' : 'none',
            }}
          >
            Disease Scans ({scans.length})
          </button>
          <button
            onClick={() => setActiveTab('diseases')}
            style={{
              padding: '0.55rem 1rem',
              borderRadius: '8px',
              fontWeight: 700,
              fontSize: '0.85rem',
              border: 'none',
              cursor: 'pointer',
              background: activeTab === 'diseases' ? '#FFFFFF' : 'transparent',
              color: activeTab === 'diseases' ? '#1C2A24' : '#65756E',
              boxShadow: activeTab === 'diseases' ? '0 2px 8px rgba(0,0,0,0.05)' : 'none',
            }}
          >
            Disease Catalog ({diseases.length})
          </button>
        </div>
      </div>

      {activeTab === 'scans' ? (
        <DataTable error={loadError}
          columns={scanColumns}
          data={scans}
          loading={loading}
          onRefresh={() => fetchScans()}
          searchPlaceholder="Search scans by disease, crop..."
          filters={[
            {
              key: 'severity',
              label: 'Severity Risk',
              options: [
                { value: 'HIGH', label: 'High' },
                { value: 'MEDIUM', label: 'Medium' },
                { value: 'LOW', label: 'Low' },
              ],
            },
          ]}
        />
      ) : (
        <DataTable error={loadError}
          columns={diseaseColumns}
          data={diseases}
          loading={loading}
          onRefresh={fetchDiseases}
          searchPlaceholder="Search disease catalog..."
        />
      )}

      {/* Detail Drawer for Scan */}
      <DetailDrawer
        isOpen={drawerOpen}
        onClose={() => setDrawerOpen(false)}
        title={selectedScan?.predicted_disease || 'AI Scan Analysis'}
        subtitle={`Scan Public ID: ${selectedScan?.public_id || ''}`}
      >
        {selectedScan && (
          <div style={{ display: 'flex', flexDirection: 'column', gap: '1.5rem' }}>
            {selectedScan.image && (
              <div style={{ borderRadius: '12px', overflow: 'hidden', border: '1px solid #E6ECE8' }}>
                <img src={selectedScan.image} alt="Crop Scan" style={{ width: '100%', maxHeight: '280px', objectFit: 'cover' }} />
              </div>
            )}

            <div style={{ padding: '1.25rem', background: '#F8FAF9', borderRadius: '12px', border: '1px solid #E6ECE8' }}>
              <div style={{ fontSize: '0.78rem', color: '#65756E', fontWeight: 700, marginBottom: '0.5rem' }}>
                AI Diagnostic Summary
              </div>
              <div style={{ display: 'grid', gridTemplateColumns: '1fr 1fr', gap: '1rem' }}>
                <div>
                  <div style={{ fontSize: '0.78rem', color: '#65756E' }}>Detected Crop</div>
                  <div style={{ fontSize: '0.92rem', fontWeight: 800, color: '#1C2A24' }}>{selectedScan.crop_detected}</div>
                </div>
                <div>
                  <div style={{ fontSize: '0.78rem', color: '#65756E' }}>Diagnosis Confidence</div>
                  <div style={{ marginTop: '0.2rem' }}>
                    <ConfidenceBar confidence={selectedScan.confidence} />
                  </div>
                </div>
              </div>
            </div>
          </div>
        )}
      </DetailDrawer>
    </div>
  );
};

export default DiseaseDetection;
