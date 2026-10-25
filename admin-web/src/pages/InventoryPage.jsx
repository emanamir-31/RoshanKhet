import React, { useState, useEffect, useRef } from 'react';
import { Package, AlertTriangle, Plus, Edit2, Trash2, Save, X } from 'lucide-react';
import DataTable from '../components/DataTable';
import StatusBadge from '../components/StatusBadge';
import ConfirmDialog from '../components/ConfirmDialog';
import { inventoryApi } from '../api';

const InventoryPage = () => {
  const [items, setItems] = useState([]);
  const [loadError, setLoadError] = useState('');
  const [loading, setLoading] = useState(true);
  const [modalOpen, setModalOpen] = useState(false);
  const [editingItem, setEditingItem] = useState(null);
  const [deleteModal, setDeleteModal] = useState({ open: false, item: null });
  const [actionLoading, setActionLoading] = useState(false);

  const [formData, setFormData] = useState({
    name: '',
    item_type: 'FERTILIZER',
    unit: 'Kg',
    initial_quantity: '100',
    low_stock_threshold: '20',
    storage_location: 'Main Warehouse',
    batch_reference: '',
    quality_status: 'GOOD',
    quality_notes: '',
  });

  const fetchInventory = async () => {
    setLoading(true);
    setLoadError('');
    try {
      const res = await inventoryApi.getInventoryItems();
      setItems(Array.isArray(res) ? res : res?.results || []);
    } catch (err) {
      console.error('Error fetching inventory:', err);
      setLoadError('Unable to load records. Use Refresh to retry.');
    } finally {
      setLoading(false);
    }
  };

  useEffect(() => {
    fetchInventory();
  }, []);

  const handleOpenAddModal = () => {
    setEditingItem(null);
    setFormData({
      name: '',
      item_type: 'FERTILIZER',
      unit: 'Kg',
      initial_quantity: '100',
      low_stock_threshold: '20',
      storage_location: 'Main Warehouse',
      batch_reference: `BATCH-${Date.now().toString().substring(7)}`,
      quality_status: 'GOOD',
      quality_notes: '',
    });
    setModalOpen(true);
  };

  const handleOpenEditModal = (item) => {
    setEditingItem(item);
    setFormData({
      name: item.name || '',
      item_type: item.item_type || 'FERTILIZER',
      unit: item.unit || 'Kg',
      initial_quantity: item.quantity || '0',
      low_stock_threshold: item.low_stock_threshold || '10',
      storage_location: item.storage_location || '',
      batch_reference: item.batch_reference || '',
      quality_status: item.quality_status || 'GOOD',
      quality_notes: item.quality_notes || '',
    });
    setModalOpen(true);
  };

  const handleSubmitLock = useRef(false);
  const handleSubmit = async (e) => {
    e.preventDefault();
    const quantity = String(formData.initial_quantity).trim();
    const threshold = String(formData.low_stock_threshold).trim();
    const validAmount = (value) => /^\d{1,12}(\.\d{1,2})?$/.test(value);
    if (!formData.name.trim() || !formData.unit.trim() || formData.name.trim().length > 150 || formData.unit.trim().length > 30 || (!editingItem && !validAmount(quantity)) || (threshold !== '' && !validAmount(threshold))) {
      alert('Enter a name, unit and non-negative quantities with at most two decimal places.');
      return;
    }
    if (handleSubmitLock.current) return;
    handleSubmitLock.current = true;
    setActionLoading(true);
    try {
      if (editingItem) {
        await inventoryApi.updateInventoryItem(editingItem.public_id, {
          name: formData.name.trim(),
          item_type: formData.item_type,
          unit: formData.unit.trim(),
          low_stock_threshold: threshold === '' ? null : threshold,
          storage_location: formData.storage_location,
          batch_reference: formData.batch_reference,
          quality_status: formData.quality_status,
          quality_notes: formData.quality_notes,
        });
      } else {
        await inventoryApi.createItem({
          name: formData.name.trim(),
          item_type: formData.item_type,
          unit: formData.unit.trim(),
          initial_quantity: quantity,
          low_stock_threshold: threshold === '' ? null : threshold,
          storage_location: formData.storage_location,
          batch_reference: formData.batch_reference,
          quality_status: formData.quality_status,
          quality_notes: formData.quality_notes,
        });
      }
      setModalOpen(false);
      await fetchInventory();
    } catch (err) {
      console.error('Error saving inventory item:', err);
      alert(err.response?.data?.detail || 'Failed to save inventory item.');
    } finally {
      handleSubmitLock.current = false;
      setActionLoading(false);
    }
  };

  const handleDeleteLock = useRef(false);
  const handleDelete = async () => {
    if (!deleteModal.item) return;
    if (handleDeleteLock.current) return;
    handleDeleteLock.current = true;
    setActionLoading(true);
    try {
      await inventoryApi.deleteItem(deleteModal.item.public_id);
      setDeleteModal({ open: false, item: null });
      await fetchInventory();
    } catch (err) {
      console.error('Error deleting inventory item:', err);
      alert('Failed to delete inventory item.');
    } finally {
      handleDeleteLock.current = false;
      setActionLoading(false);
    }
  };

  const columns = [
    {
      title: 'Item Name & Type',
      key: 'name',
      render: (val, row) => (
        <div>
          <div style={{ fontWeight: 700, color: '#1C2A24' }}>{val || 'Inventory Item'}</div>
          <div style={{ fontSize: '0.78rem', color: '#65756E' }}>Type: {row.item_type || 'General'}</div>
        </div>
      ),
    },
    {
      title: 'Stock Quantity',
      key: 'quantity',
      render: (val, row) => (
        <div>
          <div style={{ fontWeight: 800, color: '#1B3B2B' }}>
            {val} {row.unit || 'Units'}
          </div>
          {row.low_stock_threshold && Number(val) <= Number(row.low_stock_threshold) && (
            <div style={{ fontSize: '0.75rem', color: '#C5221F', fontWeight: 700, display: 'flex', alignItems: 'center', gap: '0.2rem' }}>
              <AlertTriangle size={12} /> Low Stock Alert (&lt;= {row.low_stock_threshold})
            </div>
          )}
        </div>
      ),
    },
    {
      title: 'Storage Location',
      key: 'storage_location',
      render: (val) => <span style={{ fontSize: '0.85rem' }}>{val || 'Warehouse'}</span>,
    },
    {
      title: 'Quality Status',
      key: 'quality_status',
      render: (val) => <StatusBadge status={val === 'EXCELLENT' || val === 'GOOD' ? 'APPROVED' : 'PENDING'} customLabel={val || 'Good'} />,
    },
    {
      title: 'Batch Reference',
      key: 'batch_reference',
      render: (val) => <span style={{ fontSize: '0.8rem', color: '#65756E' }}>{val || 'BATCH-001'}</span>,
    },
    {
      title: 'Actions',
      key: 'actions',
      sortable: false,
      render: (_, row) => (
        <div style={{ display: 'flex', gap: '0.4rem' }}>
          <button
            onClick={(e) => {
              e.stopPropagation();
              handleOpenEditModal(row);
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
            <Edit2 size={13} /> Edit
          </button>
          <button
            onClick={(e) => {
              e.stopPropagation();
              setDeleteModal({ open: true, item: row });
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
              display: 'inline-flex',
              alignItems: 'center',
              gap: '0.25rem',
            }}
          >
            <Trash2 size={13} /> Delete
          </button>
        </div>
      ),
    },
  ];

  return (
    <div style={{ display: 'flex', flexDirection: 'column', gap: '1.5rem' }}>
      <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center' }}>
        <div>
          <h2 style={{ fontSize: '1.5rem', fontWeight: 800, color: '#1C2A24', margin: 0 }}>
            Agricultural Inventory & Stock
          </h2>
          <p style={{ fontSize: '0.88rem', color: '#65756E', margin: '0.2rem 0 0 0' }}>
            Monitor warehouse stock, create new stock items, edit quantities, and delete obsolete inventory.
          </p>
        </div>

        <button onClick={handleOpenAddModal} className="btn-primary" style={{ display: 'inline-flex', alignItems: 'center', gap: '0.4rem' }}>
          <Plus size={16} /> Add Stock Item
        </button>
      </div>

      <DataTable error={loadError}
        columns={columns}
        data={items}
        loading={loading}
        onRefresh={fetchInventory}
        searchPlaceholder="Search inventory items by name, type, batch..."
      />

      {/* Create / Edit Inventory Modal */}
      {modalOpen && (
        <div style={{ position: 'fixed', inset: 0, background: 'rgba(0,0,0,0.5)', zIndex: 1000, display: 'flex', alignItems: 'center', justifyContent: 'center' }}>
          <div style={{ background: '#FFFFFF', borderRadius: '16px', width: '550px', maxWidth: '90%', padding: '1.75rem', boxShadow: '0 20px 25px -5px rgba(0,0,0,0.1)' }}>
            <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', marginBottom: '1.25rem' }}>
              <h3 style={{ fontSize: '1.2rem', fontWeight: 800, color: '#1C2A24', margin: 0 }}>
                {editingItem ? 'Edit Inventory Item' : 'Add New Stock Item'}
              </h3>
              <button disabled={actionLoading} onClick={() => setModalOpen(false)} style={{ border: 'none', background: 'transparent', cursor: 'pointer' }}>
                <X size={20} color="#65756E" />
              </button>
            </div>

            <form onSubmit={handleSubmit} style={{ display: 'flex', flexDirection: 'column', gap: '1rem' }}>
              <div>
                <label style={{ display: 'block', fontSize: '0.8rem', fontWeight: 700, color: '#1C2A24', marginBottom: '0.3rem' }}>Item Name</label>
                <input
                  type="text"
                  required
                  maxLength={150}
                  value={formData.name}
                  onChange={(e) => setFormData({ ...formData, name: e.target.value })}
                  style={{ width: '100%', padding: '0.6rem', borderRadius: '8px', border: '1px solid #E6ECE8' }}
                  placeholder="e.g. Nativo Fungicide 250g"
                />
              </div>

              <div style={{ display: 'grid', gridTemplateColumns: '1fr 1fr', gap: '1rem' }}>
                <div>
                  <label style={{ display: 'block', fontSize: '0.8rem', fontWeight: 700, color: '#1C2A24', marginBottom: '0.3rem' }}>Item Category / Type</label>
                  <select
                    value={formData.item_type}
                    onChange={(e) => setFormData({ ...formData, item_type: e.target.value })}
                    style={{ width: '100%', padding: '0.6rem', borderRadius: '8px', border: '1px solid #E6ECE8' }}
                  >
                    <option value="FERTILIZER">Fertilizer</option>
                    <option value="SEED">Seed</option>
                    <option value="HARVESTED_WHEAT">Harvested Wheat</option>
                    <option value="OTHER">Other Agrochemical / Equipment</option>
                  </select>
                </div>

                <div>
                  <label style={{ display: 'block', fontSize: '0.8rem', fontWeight: 700, color: '#1C2A24', marginBottom: '0.3rem' }}>Unit</label>
                  <input
                    type="text"
                    required
                  maxLength={30}
                    value={formData.unit}
                    onChange={(e) => setFormData({ ...formData, unit: e.target.value })}
                    style={{ width: '100%', padding: '0.6rem', borderRadius: '8px', border: '1px solid #E6ECE8' }}
                    placeholder="e.g. Kg, Bags, Packs"
                  />
                </div>
              </div>

              <div style={{ display: 'grid', gridTemplateColumns: '1fr 1fr', gap: '1rem' }}>
                {!editingItem && (
                  <div>
                    <label style={{ display: 'block', fontSize: '0.8rem', fontWeight: 700, color: '#1C2A24', marginBottom: '0.3rem' }}>Initial Quantity</label>
                    <input
                      type="number"
                    min="0"
                    step="0.01"
                    max="999999999999.99"
                      required
                      maxLength={15}
                      value={formData.initial_quantity}
                      onChange={(e) => setFormData({ ...formData, initial_quantity: e.target.value })}
                      style={{ width: '100%', padding: '0.6rem', borderRadius: '8px', border: '1px solid #E6ECE8' }}
                    />
                  </div>
                )}

                <div>
                  <label style={{ display: 'block', fontSize: '0.8rem', fontWeight: 700, color: '#1C2A24', marginBottom: '0.3rem' }}>Low Stock Alert Threshold</label>
                  <input
                    type="number"
                    min="0"
                    step="0.01"
                    max="999999999999.99"
                    value={formData.low_stock_threshold}
                    maxLength={15}
                    onChange={(e) => setFormData({ ...formData, low_stock_threshold: e.target.value })}
                    style={{ width: '100%', padding: '0.6rem', borderRadius: '8px', border: '1px solid #E6ECE8' }}
                  />
                </div>
              </div>

              <div>
                <label style={{ display: 'block', fontSize: '0.8rem', fontWeight: 700, color: '#1C2A24', marginBottom: '0.3rem' }}>Storage Location</label>
                <input
                  type="text"
                  value={formData.storage_location}
                  maxLength={200}
                  onChange={(e) => setFormData({ ...formData, storage_location: e.target.value })}
                  style={{ width: '100%', padding: '0.6rem', borderRadius: '8px', border: '1px solid #E6ECE8' }}
                  placeholder="e.g. Multan Warehouse Shed B"
                />
              </div>

              <div style={{ display: 'flex', justifyContent: 'flex-end', gap: '0.75rem', marginTop: '1rem' }}>
                <button type="button" disabled={actionLoading} onClick={() => setModalOpen(false)} style={{ padding: '0.6rem 1.2rem', borderRadius: '8px', border: '1px solid #E6ECE8', background: '#FFFFFF', fontWeight: 700, cursor: 'pointer' }}>
                  Cancel
                </button>
                <button type="submit" disabled={actionLoading} className="btn-primary" style={{ display: 'inline-flex', alignItems: 'center', gap: '0.4rem' }}>
                  <Save size={16} /> {actionLoading ? 'Saving...' : 'Save Stock Item'}
                </button>
              </div>
            </form>
          </div>
        </div>
      )}

      {/* Delete Confirmation Modal */}
      <ConfirmDialog
        isOpen={deleteModal.open}
        onClose={() => setDeleteModal({ open: false, item: null })}
        onConfirm={handleDelete}
        title="Delete Stock Item"
        message={`Are you sure you want to permanently delete '${deleteModal.item?.name}' from the inventory database?`}
        confirmText="Delete Permanently"
        confirmColor="#C5221F"
        loading={actionLoading}
      />
    </div>
  );
};

export default InventoryPage;
