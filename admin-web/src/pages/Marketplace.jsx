import React, { useState, useEffect, useRef } from 'react';
import { ShoppingBag, CheckCircle, XCircle, Clock, DollarSign, Package, Eye, Tag } from 'lucide-react';
import DataTable from '../components/DataTable';
import StatusBadge from '../components/StatusBadge';
import DetailDrawer from '../components/DetailDrawer';
import ConfirmDialog from '../components/ConfirmDialog';
import { marketplaceApi, adminApi, orderApi, paymentApi } from '../api';

const Marketplace = () => {
  const [activeTab, setActiveTab] = useState('pending'); // 'pending' | 'listings' | 'orders' | 'payments'
  const [dataList, setDataList] = useState([]);
  const [loadError, setLoadError] = useState('');
  const [loading, setLoading] = useState(true);
  const [selectedItem, setSelectedItem] = useState(null);
  const [drawerOpen, setDrawerOpen] = useState(false);
  const [confirmModal, setConfirmModal] = useState({ open: false, listing: null, action: null });
  const [actionLoading, setActionLoading] = useState(false);

  const fetchData = async () => {
    setLoading(true);
    setLoadError('');
    try {
      let res;
      if (activeTab === 'pending') {
        res = await adminApi.getPendingListings();
      } else if (activeTab === 'listings') {
        res = await marketplaceApi.getListings();
      } else if (activeTab === 'orders') {
        res = await orderApi.getOrders();
      } else if (activeTab === 'payments') {
        res = await paymentApi.getTransactions();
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

  const handleApproveLock = useRef(false);
  const handleApprove = async (listing) => {
    if (handleApproveLock.current) return;
    handleApproveLock.current = true;
    setActionLoading(true);
    try {
      await adminApi.approveListing(listing.public_id);
      await fetchData();
    } catch (err) {
      console.error('Error approving listing:', err);
      alert('Failed to approve listing.');
    } finally {
      handleApproveLock.current = false;
      setActionLoading(false);
    }
  };

  const handleRejectLock = useRef(false);
  const handleReject = async (reason) => {
    if (!confirmModal.listing) return;
    if (handleRejectLock.current) return;
    handleRejectLock.current = true;
    setActionLoading(true);
    try {
      await adminApi.rejectListing(confirmModal.listing.public_id, reason);
      setConfirmModal({ open: false, listing: null, action: null });
      await fetchData();
    } catch (err) {
      console.error('Error rejecting listing:', err);
      alert('Failed to reject listing.');
    } finally {
      handleRejectLock.current = false;
      setActionLoading(false);
    }
  };

  const handleDelistLock = useRef(false);
  const handleDelist = async (reason) => {
    if (!confirmModal.listing) return;
    if (handleDelistLock.current) return;
    handleDelistLock.current = true;
    setActionLoading(true);
    try {
      await adminApi.delistListing(confirmModal.listing.public_id, reason);
      setConfirmModal({ open: false, listing: null, action: null });
      await fetchData();
    } catch (err) {
      console.error('Error delisting item:', err);
      alert('Failed to delist produce item.');
    } finally {
      handleDelistLock.current = false;
      setActionLoading(false);
    }
  };

  const listingColumns = [
    {
      title: 'Produce Title & Category',
      key: 'title',
      render: (val, row) => (
        <div>
          <div style={{ fontWeight: 700, color: '#1C2A24' }}>{val || 'Produce Item'}</div>
          <div style={{ fontSize: '0.78rem', color: '#65756E' }}>
            Category: {row.category} • Crop: {row.crop_type}
          </div>
        </div>
      ),
    },
    {
      title: 'Seller',
      key: 'seller',
      render: (val) => <span style={{ fontWeight: 600 }}>{val?.full_name || val?.email || 'Seller'}</span>,
    },
    {
      title: 'Price & Quantity',
      key: 'price',
      render: (val, row) => (
        <div>
          <div style={{ fontWeight: 800, color: '#1B3B2B' }}>PKR {val}</div>
          <div style={{ fontSize: '0.78rem', color: '#65756E' }}>
            {row.quantity} {row.quantity_unit || 'Kg'}
          </div>
        </div>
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
      key: 'status',
      render: (val) => <StatusBadge status={val} />,
    },
    {
      title: 'Actions',
      key: 'actions',
      sortable: false,
      render: (_, row) => (
        <div style={{ display: 'flex', gap: '0.4rem' }}>
          {row.status === 'PENDING_APPROVAL' && (
            <>
              <button
                disabled={actionLoading}
                onClick={(e) => {
                  e.stopPropagation();
                  handleApprove(row);
                }}
                style={{
                  padding: '0.35rem 0.65rem',
                  borderRadius: '6px',
                  border: 'none',
                  background: '#E6F4EA',
                  color: '#137333',
                  fontWeight: 700,
                  fontSize: '0.78rem',
                  cursor: 'pointer',
                }}
              >
                Approve
              </button>
              <button
                disabled={actionLoading}
                onClick={(e) => {
                  e.stopPropagation();
                  setConfirmModal({ open: true, listing: row, action: 'reject' });
                }}
                style={{
                  padding: '0.35rem 0.65rem',
                  borderRadius: '6px',
                  border: 'none',
                  background: '#FCE8E6',
                  color: '#C5221F',
                  fontWeight: 700,
                  fontSize: '0.78rem',
                  cursor: 'pointer',
                }}
              >
                Reject
              </button>
            </>
          )}
          {row.status === 'ACTIVE' && (
            <button
              onClick={(e) => {
                e.stopPropagation();
                setConfirmModal({ open: true, listing: row, action: 'delist' });
              }}
              style={{
                padding: '0.35rem 0.65rem',
                borderRadius: '6px',
                border: 'none',
                background: '#FEF7E0',
                color: '#B06000',
                fontWeight: 700,
                fontSize: '0.78rem',
                cursor: 'pointer',
              }}
            >
              Unlist Item
            </button>
          )}
          <button
            onClick={() => {
              setSelectedItem(row);
              setDrawerOpen(true);
            }}
            style={{
              padding: '0.35rem 0.65rem',
              borderRadius: '6px',
              border: '1px solid #E6ECE8',
              background: '#FFFFFF',
              color: '#65756E',
              fontWeight: 700,
              fontSize: '0.78rem',
              cursor: 'pointer',
            }}
          >
            View
          </button>
        </div>
      ),
    },
  ];

  const orderColumns = [
    {
      title: 'Order Reference',
      key: 'public_id',
      render: (val) => <span style={{ fontWeight: 700 }}>#{String(val).substring(0, 8)}</span>,
    },
    {
      title: 'Buyer & Seller',
      key: 'buyer',
      render: (_, row) => (
        <div style={{ fontSize: '0.82rem' }}>
          <div>Buyer: <strong>{row.buyer?.full_name || 'Buyer'}</strong></div>
          <div style={{ color: '#65756E' }}>Seller: {row.seller?.full_name || 'Seller'}</div>
        </div>
      ),
    },
    {
      title: 'Total Amount',
      key: 'total_amount',
      render: (val) => <span style={{ fontWeight: 800, color: '#1B3B2B' }}>PKR {val}</span>,
    },
    {
      title: 'Order Status',
      key: 'status',
      render: (val) => <StatusBadge status={val} />,
    },
    {
      title: 'Payment Status',
      key: 'payment_status',
      render: (val) => <StatusBadge status={val} />,
    },
    {
      title: 'Actions',
      key: 'actions',
      sortable: false,
      render: (_, row) => (
        <button
          onClick={(e) => {
            e.stopPropagation();
            setSelectedItem(row);
            setDrawerOpen(true);
          }}
          style={{
            padding: '0.35rem 0.65rem',
            borderRadius: '6px',
            border: '1px solid #E6ECE8',
            background: '#FFFFFF',
            color: '#1B3B2B',
            fontWeight: 700,
            fontSize: '0.78rem',
            cursor: 'pointer',
            display: 'inline-flex',
            alignItems: 'center',
            gap: '0.25rem',
          }}
        >
          <Eye size={13} /> View Order
        </button>
      ),
    },
  ];

  const paymentColumns = [
    {
      title: 'Transaction Reference',
      key: 'provider_reference',
      render: (val, row) => (
        <div>
          <div style={{ fontWeight: 700, color: '#1C2A24' }}>{val || `TXN-${row.id}`}</div>
          <div style={{ fontSize: '0.78rem', color: '#65756E' }}>Provider: {row.provider || 'Mock'}</div>
        </div>
      ),
    },
    {
      title: 'Amount',
      key: 'amount',
      render: (val, row) => (
        <span style={{ fontWeight: 800, color: '#137333' }}>
          {row.currency || 'PKR'} {val}
        </span>
      ),
    },
    {
      title: 'Status',
      key: 'status',
      render: (val) => <StatusBadge status={val} />,
    },
    {
      title: 'Created Date',
      key: 'created_at',
      render: (val) => (val ? new Date(val).toLocaleString() : '-'),
    },
    {
      title: 'Actions',
      key: 'actions',
      sortable: false,
      render: (_, row) => (
        <button
          onClick={(e) => {
            e.stopPropagation();
            setSelectedItem(row);
            setDrawerOpen(true);
          }}
          style={{
            padding: '0.35rem 0.65rem',
            borderRadius: '6px',
            border: '1px solid #E6ECE8',
            background: '#FFFFFF',
            color: '#65756E',
            fontWeight: 700,
            fontSize: '0.78rem',
            cursor: 'pointer',
          }}
        >
          View Details
        </button>
      ),
    },
  ];

  return (
    <div style={{ display: 'flex', flexDirection: 'column', gap: '1.5rem' }}>
      <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', flexWrap: 'wrap', gap: '1rem' }}>
        <div>
          <h2 style={{ fontSize: '1.5rem', fontWeight: 800, color: '#1C2A24', margin: 0 }}>
            Marketplace, Orders & Payments
          </h2>
          <p style={{ fontSize: '0.88rem', color: '#65756E', margin: '0.2rem 0 0 0' }}>
            Approve produce listings, track transactions, orders, and payment histories.
          </p>
        </div>

        {/* Tab Switcher */}
        <div style={{ display: 'flex', background: '#EAEFEA', padding: '0.25rem', borderRadius: '10px' }}>
          <button
            onClick={() => setActiveTab('pending')}
            style={{
              padding: '0.55rem 0.9rem',
              borderRadius: '8px',
              fontWeight: 700,
              fontSize: '0.82rem',
              border: 'none',
              cursor: 'pointer',
              background: activeTab === 'pending' ? '#FFFFFF' : 'transparent',
              color: activeTab === 'pending' ? '#1C2A24' : '#65756E',
            }}
          >
            Pending Approval Queue
          </button>
          <button
            onClick={() => setActiveTab('listings')}
            style={{
              padding: '0.55rem 0.9rem',
              borderRadius: '8px',
              fontWeight: 700,
              fontSize: '0.82rem',
              border: 'none',
              cursor: 'pointer',
              background: activeTab === 'listings' ? '#FFFFFF' : 'transparent',
              color: activeTab === 'listings' ? '#1C2A24' : '#65756E',
            }}
          >
            All Listings
          </button>
          <button
            onClick={() => setActiveTab('orders')}
            style={{
              padding: '0.55rem 0.9rem',
              borderRadius: '8px',
              fontWeight: 700,
              fontSize: '0.82rem',
              border: 'none',
              cursor: 'pointer',
              background: activeTab === 'orders' ? '#FFFFFF' : 'transparent',
              color: activeTab === 'orders' ? '#1C2A24' : '#65756E',
            }}
          >
            Orders
          </button>
          <button
            onClick={() => setActiveTab('payments')}
            style={{
              padding: '0.55rem 0.9rem',
              borderRadius: '8px',
              fontWeight: 700,
              fontSize: '0.82rem',
              border: 'none',
              cursor: 'pointer',
              background: activeTab === 'payments' ? '#FFFFFF' : 'transparent',
              color: activeTab === 'payments' ? '#1C2A24' : '#65756E',
            }}
          >
            Payments
          </button>
        </div>
      </div>

      <DataTable error={loadError}
        columns={
          activeTab === 'orders'
            ? orderColumns
            : activeTab === 'payments'
            ? paymentColumns
            : listingColumns
        }
        data={dataList}
        loading={loading}
        onRefresh={fetchData}
        searchPlaceholder={`Search ${activeTab}...`}
        onRowClick={(row) => {
          setSelectedItem(row);
          setDrawerOpen(true);
        }}
      />

      {/* Item Detail Drawer */}
      <DetailDrawer
        isOpen={drawerOpen}
        onClose={() => setDrawerOpen(false)}
        title={selectedItem?.title || selectedItem?.public_id ? `Order #${String(selectedItem?.public_id).substring(0,8)}` : 'Marketplace Item Details'}
        subtitle={`Type: ${activeTab.toUpperCase()} • ID: ${selectedItem?.public_id || ''}`}
      >
        {selectedItem && (
          <div style={{ display: 'flex', flexDirection: 'column', gap: '1.25rem' }}>
            <div style={{ padding: '1rem', background: '#FAFBFB', borderRadius: '10px', border: '1px solid #E6ECE8' }}>
              <div style={{ fontSize: '0.78rem', color: '#65756E', fontWeight: 700 }}>Status Badge</div>
              <div style={{ marginTop: '0.25rem' }}>
                <StatusBadge status={selectedItem.status || selectedItem.payment_status} />
              </div>
            </div>

            {selectedItem.buyer && (
              <div style={{ display: 'grid', gridTemplateColumns: '1fr 1fr', gap: '1rem' }}>
                <div>
                  <div style={{ fontSize: '0.78rem', color: '#65756E', fontWeight: 700 }}>Buyer</div>
                  <div style={{ fontWeight: 700, color: '#1C2A24' }}>{selectedItem.buyer?.full_name || selectedItem.buyer?.email}</div>
                </div>
                <div>
                  <div style={{ fontSize: '0.78rem', color: '#65756E', fontWeight: 700 }}>Seller</div>
                  <div style={{ fontWeight: 700, color: '#1C2A24' }}>{selectedItem.seller?.full_name || selectedItem.seller?.email}</div>
                </div>
                <div>
                  <div style={{ fontSize: '0.78rem', color: '#65756E', fontWeight: 700 }}>Total Order Amount</div>
                  <div style={{ fontWeight: 800, color: '#1B3B2B', fontSize: '1.1rem' }}>PKR {selectedItem.total_amount}</div>
                </div>
                <div>
                  <div style={{ fontSize: '0.78rem', color: '#65756E', fontWeight: 700 }}>Quantity</div>
                  <div style={{ fontWeight: 600 }}>{selectedItem.quantity} Units</div>
                </div>
                {selectedItem.delivery_address && (
                  <div style={{ gridColumn: 'span 2' }}>
                    <div style={{ fontSize: '0.78rem', color: '#65756E', fontWeight: 700 }}>Delivery Address</div>
                    <div style={{ fontWeight: 600, color: '#1C2A24' }}>{selectedItem.delivery_address}</div>
                    {selectedItem.contact_phone && (
                      <div style={{ fontSize: '0.8rem', color: '#65756E', marginTop: '0.2rem' }}>Contact: {selectedItem.contact_phone}</div>
                    )}
                  </div>
                )}
              </div>
            )}

            {selectedItem.title && (
              <div style={{ display: 'grid', gridTemplateColumns: '1fr 1fr', gap: '1rem' }}>
                <div>
                  <div style={{ fontSize: '0.78rem', color: '#65756E', fontWeight: 700 }}>Produce Title</div>
                  <div style={{ fontWeight: 700, color: '#1C2A24' }}>{selectedItem.title}</div>
                </div>
                <div>
                  <div style={{ fontSize: '0.78rem', color: '#65756E', fontWeight: 700 }}>Category & Crop</div>
                  <div style={{ fontWeight: 600, color: '#1C2A24' }}>{selectedItem.category} ({selectedItem.crop_type})</div>
                </div>
                <div>
                  <div style={{ fontSize: '0.78rem', color: '#65756E', fontWeight: 700 }}>Price</div>
                  <div style={{ fontWeight: 800, color: '#1B3B2B' }}>PKR {selectedItem.price} / {selectedItem.quantity_unit}</div>
                </div>
                <div>
                  <div style={{ fontSize: '0.78rem', color: '#65756E', fontWeight: 700 }}>Location</div>
                  <div style={{ fontWeight: 600 }}>{[selectedItem.city, selectedItem.district, selectedItem.province].filter(Boolean).join(', ')}</div>
                </div>
                {selectedItem.description && (
                  <div style={{ gridColumn: 'span 2' }}>
                    <div style={{ fontSize: '0.78rem', color: '#65756E', fontWeight: 700 }}>Description</div>
                    <div style={{ fontSize: '0.88rem', color: '#1C2A24', marginTop: '0.2rem' }}>{selectedItem.description}</div>
                  </div>
                )}
              </div>
            )}
          </div>
        )}
      </DetailDrawer>

      {/* Confirmation Modal for Rejection or Delisting */}
      <ConfirmDialog
        isOpen={confirmModal.open}
        onClose={() => setConfirmModal({ open: false, listing: null, action: null })}
        onConfirm={confirmModal.action === 'delist' ? handleDelist : handleReject}
        title={confirmModal.action === 'delist' ? 'Unlist Produce Listing' : 'Reject Produce Listing'}
        message={confirmModal.action === 'delist' ? `Provide a reason for unlisting '${confirmModal.listing?.title}' from the marketplace.` : `Please provide a clear rejection reason for '${confirmModal.listing?.title}'.`}
        confirmText={confirmModal.action === 'delist' ? 'Unlist Item' : 'Reject Listing'}
        confirmColor={confirmModal.action === 'delist' ? '#B06000' : '#C5221F'}
        requireReason={true}
        reasonPlaceholder="Reason for unlisting or rejecting listing..."
        loading={actionLoading}
      />
    </div>
  );
};

export default Marketplace;
