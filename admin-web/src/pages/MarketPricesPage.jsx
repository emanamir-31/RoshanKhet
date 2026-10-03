import React, { useState, useEffect } from 'react';
import { TrendingUp, Store, DollarSign, Calendar, Eye } from 'lucide-react';
import DataTable from '../components/DataTable';
import StatusBadge from '../components/StatusBadge';
import { marketPricesApi } from '../api';

const MarketPricesPage = () => {
  const [activeTab, setActiveTab] = useState('prices'); // 'prices' | 'commodities' | 'markets' | 'watches'
  const [dataList, setDataList] = useState([]);
  const [loadError, setLoadError] = useState('');
  const [loading, setLoading] = useState(true);

  const fetchData = async () => {
    setLoading(true);
    setLoadError('');
    try {
      let res;
      if (activeTab === 'prices') {
        res = await marketPricesApi.getPrices();
      } else if (activeTab === 'commodities') {
        res = await marketPricesApi.getCommodities();
      } else if (activeTab === 'markets') {
        res = await marketPricesApi.getMarkets();
      } else if (activeTab === 'watches') {
        res = await marketPricesApi.getPriceWatches();
      }
      setDataList(Array.isArray(res) ? res : res?.results || []);
    } catch (err) {
      console.error(`Error fetching ${activeTab}:`, err);
      setLoadError('Unable to load records. Use Refresh to retry.');
    } finally {
      setLoading(false);
    }
  };

  useEffect(() => {
    fetchData();
  }, [activeTab]);

  const handleTogglePriceActive = async (priceItem) => {
    try {
      await adminApi.togglePriceActive(priceItem.public_id);
      await fetchData();
    } catch (err) {
      console.error('Error toggling price active state:', err);
      alert('Failed to update mandi rate visibility.');
    }
  };

  const priceColumns = [
    {
      title: 'Commodity & Market',
      key: 'market_name',
      render: (val, row) => (
        <div>
          <div style={{ fontWeight: 700, color: '#1C2A24' }}>
            {row.commodity?.name || row.commodity_name || 'Crop Produce'}
          </div>
          <div style={{ fontSize: '0.78rem', color: '#65756E' }}>
            Market: {val || row.city || 'Mandi'}
          </div>
        </div>
      ),
    },
    {
      title: 'Min / Max Price',
      key: 'min_price',
      render: (val, row) => (
        <span style={{ fontSize: '0.85rem' }}>
          PKR {val || '-'} – {row.max_price || '-'}
        </span>
      ),
    },
    {
      title: 'Average Price',
      key: 'average_price',
      render: (val, row) => (
        <span style={{ fontWeight: 800, color: '#1B3B2B' }}>
          PKR {val} / {row.unit || '40kg'}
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
      title: 'Status',
      key: 'is_active',
      render: (val) => <StatusBadge status={val !== false ? 'ACTIVE' : 'SUSPENDED'} customLabel={val !== false ? 'Active Rate' : 'Hidden Rate'} />,
    },
    {
      title: 'Actions',
      key: 'actions',
      sortable: false,
      render: (_, row) => (
        <button
          onClick={(e) => {
            e.stopPropagation();
            handleTogglePriceActive(row);
          }}
          style={{
            padding: '0.35rem 0.65rem',
            borderRadius: '6px',
            border: 'none',
            background: row.is_active !== false ? '#FEF7E0' : '#E6F4EA',
            color: row.is_active !== false ? '#B06000' : '#137333',
            fontWeight: 700,
            fontSize: '0.78rem',
            cursor: 'pointer',
          }}
        >
          {row.is_active !== false ? 'Hide Rate' : 'Unhide Rate'}
        </button>
      ),
    },
  ];

  const commodityColumns = [
    {
      title: 'Commodity Name',
      key: 'name',
      render: (val) => <span style={{ fontWeight: 700 }}>{val}</span>,
    },
    {
      title: 'Category',
      key: 'category',
      render: (val) => <span style={{ fontSize: '0.85rem' }}>{val}</span>,
    },
    {
      title: 'Unit',
      key: 'unit',
      render: (val) => <span style={{ fontWeight: 600 }}>{val || '40kg'}</span>,
    },
    {
      title: 'Status',
      key: 'is_active',
      render: (val) => <StatusBadge status={val ? 'ACTIVE' : 'INACTIVE'} />,
    },
  ];

  const marketColumns = [
    {
      title: 'Mandi Market Name',
      key: 'name',
      render: (val) => <span style={{ fontWeight: 700 }}>{val}</span>,
    },
    {
      title: 'Location',
      key: 'city',
      render: (_, row) => (
        <span style={{ fontSize: '0.85rem' }}>
          {[row.city, row.district, row.province].filter(Boolean).join(', ')}
        </span>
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
      <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', flexWrap: 'wrap', gap: '1rem' }}>
        <div>
          <h2 style={{ fontSize: '1.5rem', fontWeight: 800, color: '#1C2A24', margin: 0 }}>
            Market Intelligence & Mandi Rates
          </h2>
          <p style={{ fontSize: '0.88rem', color: '#65756E', margin: '0.2rem 0 0 0' }}>
            Track Mandi market prices, agricultural commodities, and price alert subscriptions.
          </p>
        </div>

        <div style={{ display: 'flex', background: '#EAEFEA', padding: '0.25rem', borderRadius: '10px' }}>
          <button
            onClick={() => setActiveTab('prices')}
            style={{
              padding: '0.55rem 0.9rem',
              borderRadius: '8px',
              fontWeight: 700,
              fontSize: '0.82rem',
              border: 'none',
              cursor: 'pointer',
              background: activeTab === 'prices' ? '#FFFFFF' : 'transparent',
              color: activeTab === 'prices' ? '#1C2A24' : '#65756E',
            }}
          >
            Mandi Rates
          </button>
          <button
            onClick={() => setActiveTab('commodities')}
            style={{
              padding: '0.55rem 0.9rem',
              borderRadius: '8px',
              fontWeight: 700,
              fontSize: '0.82rem',
              border: 'none',
              cursor: 'pointer',
              background: activeTab === 'commodities' ? '#FFFFFF' : 'transparent',
              color: activeTab === 'commodities' ? '#1C2A24' : '#65756E',
            }}
          >
            Commodities
          </button>
          <button
            onClick={() => setActiveTab('markets')}
            style={{
              padding: '0.55rem 0.9rem',
              borderRadius: '8px',
              fontWeight: 700,
              fontSize: '0.82rem',
              border: 'none',
              cursor: 'pointer',
              background: activeTab === 'markets' ? '#FFFFFF' : 'transparent',
              color: activeTab === 'markets' ? '#1C2A24' : '#65756E',
            }}
          >
            Markets Catalog
          </button>
        </div>
      </div>

      <DataTable error={loadError}
        columns={
          activeTab === 'commodities'
            ? commodityColumns
            : activeTab === 'markets'
            ? marketColumns
            : priceColumns
        }
        data={dataList}
        loading={loading}
        onRefresh={fetchData}
        searchPlaceholder={`Search ${activeTab}...`}
      />
    </div>
  );
};

export default MarketPricesPage;
