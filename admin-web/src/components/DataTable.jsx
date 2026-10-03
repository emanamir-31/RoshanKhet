import React, { useState, useMemo } from 'react';
import { Search, ChevronDown, ChevronUp, ChevronLeft, ChevronRight, Filter, RefreshCw } from 'lucide-react';

const DataTable = ({
  columns = [],
  data = [],
  loading = false,
  error = null,
  searchPlaceholder = 'Search records...',
  searchField,
  filters = [],
  onRefresh,
  emptyMessage = 'No records found.',
  initialPageSize = 10,
  rowKey = 'id',
  onRowClick,
}) => {
  const [searchTerm, setSearchTerm] = useState('');
  const [activeFilters, setActiveFilters] = useState({});
  const [sortColumn, setSortColumn] = useState(null);
  const [sortDirection, setSortDirection] = useState('asc'); // 'asc' | 'desc'
  const [currentPage, setCurrentPage] = useState(1);
  const [pageSize, setPageSize] = useState(initialPageSize);

  // Filter logic
  const filteredData = useMemo(() => {
    let result = [...data];

    // Filter by search term across defined searchField or string properties
    if (searchTerm.trim()) {
      const lower = searchTerm.trim().toLowerCase();
      result = result.filter((item) => {
        if (searchField && typeof searchField === 'function') {
          return searchField(item, lower);
        }
        return Object.values(item).some((val) => {
          if (val === null || val === undefined) return false;
          if (typeof val === 'object') return false;
          return String(val).toLowerCase().includes(lower);
        });
      });
    }

    // Filter by dropdown filters
    Object.keys(activeFilters).forEach((filterKey) => {
      const selectedVal = activeFilters[filterKey];
      if (selectedVal && selectedVal !== 'ALL') {
        result = result.filter((item) => String(item[filterKey]) === String(selectedVal));
      }
    });

    // Sorting logic
    if (sortColumn) {
      result.sort((a, b) => {
        let valA = a[sortColumn];
        let valB = b[sortColumn];

        if (valA === null || valA === undefined) return 1;
        if (valB === null || valB === undefined) return -1;

        if (typeof valA === 'string') {
          valA = valA.toLowerCase();
          valB = String(valB).toLowerCase();
        }

        if (valA < valB) return sortDirection === 'asc' ? -1 : 1;
        if (valA > valB) return sortDirection === 'asc' ? 1 : -1;
        return 0;
      });
    }

    return result;
  }, [data, searchTerm, activeFilters, sortColumn, sortDirection, searchField]);

  // Pagination logic
  const totalPages = Math.ceil(filteredData.length / pageSize) || 1;
  const visiblePage = Math.min(currentPage, totalPages);
  const paginatedData = useMemo(() => {
    const start = (visiblePage - 1) * pageSize;
    return filteredData.slice(start, start + pageSize);
  }, [filteredData, visiblePage, pageSize]);

  const handleSort = (colKey) => {
    if (sortColumn === colKey) {
      if (sortDirection === 'asc') setSortDirection('desc');
      else {
        setSortColumn(null);
        setSortDirection('asc');
      }
    } else {
      setSortColumn(colKey);
      setSortDirection('asc');
    }
  };

  const handleFilterChange = (key, value) => {
    setActiveFilters((prev) => ({ ...prev, [key]: value }));
    setCurrentPage(1);
  };

  return (
    <div
      style={{
        background: '#FFFFFF',
        borderRadius: '16px',
        border: '1px solid #E6ECE8',
        boxShadow: '0 4px 20px rgba(0,0,0,0.02)',
        overflow: 'hidden',
      }}
    >
      {error && <p role="alert" style={{ padding: '1rem', color: '#C5221F' }}>{error}</p>}
      {/* Control Bar */}
      <div
        style={{
          padding: '1.25rem 1.5rem',
          borderBottom: '1px solid #E6ECE8',
          display: 'flex',
          flexWrap: 'wrap',
          gap: '1rem',
          alignItems: 'center',
          justifyContent: 'space-between',
          background: '#FAFBFB',
        }}
      >
        {/* Search */}
        <div style={{ position: 'relative', flex: '1 1 260px', maxWidth: '380px' }}>
          <Search
            size={18}
            style={{
              position: 'absolute',
              left: '12px',
              top: '50%',
              transform: 'translateY(-50%)',
              color: '#94A39D',
            }}
          />
          <input
            type="text"
            value={searchTerm}
            onChange={(e) => {
              setSearchTerm(e.target.value);
              setCurrentPage(1);
            }}
            placeholder={searchPlaceholder}
            style={{
              width: '100%',
              padding: '0.6rem 1rem 0.6rem 2.4rem',
              borderRadius: '10px',
              border: '1px solid #E6ECE8',
              outline: 'none',
              fontSize: '0.88rem',
              background: '#FFFFFF',
            }}
          />
        </div>

        {/* Filters & Actions */}
        <div style={{ display: 'flex', alignItems: 'center', gap: '0.75rem', flexWrap: 'wrap' }}>
          {filters.map((filter) => (
            <div key={filter.key} style={{ display: 'flex', alignItems: 'center', gap: '0.4rem' }}>
              <select
                value={activeFilters[filter.key] || 'ALL'}
                onChange={(e) => handleFilterChange(filter.key, e.target.value)}
                style={{
                  padding: '0.55rem 0.85rem',
                  borderRadius: '10px',
                  border: '1px solid #E6ECE8',
                  background: '#FFFFFF',
                  color: '#1C2A24',
                  fontSize: '0.85rem',
                  fontWeight: 600,
                  outline: 'none',
                  cursor: 'pointer',
                }}
              >
                <option value="ALL">All {filter.label}</option>
                {filter.options.map((opt) => (
                  <option key={opt.value} value={opt.value}>
                    {opt.label}
                  </option>
                ))}
              </select>
            </div>
          ))}

          {onRefresh && (
            <button
              disabled={loading}
              onClick={onRefresh}
              style={{
                display: 'flex',
                alignItems: 'center',
                gap: '0.4rem',
                padding: '0.55rem 0.85rem',
                borderRadius: '10px',
                border: '1px solid #E6ECE8',
                background: '#FFFFFF',
                color: '#65756E',
                fontSize: '0.85rem',
                fontWeight: 600,
                cursor: 'pointer',
              }}
            >
              <RefreshCw size={16} /> Refresh
            </button>
          )}
        </div>
      </div>

      {/* Table Container */}
      <div style={{ overflowX: 'auto' }}>
        <table style={{ width: '100%', borderCollapse: 'collapse', textAlign: 'left' }}>
          <thead>
            <tr style={{ background: '#F8FAF9', borderBottom: '1px solid #E6ECE8' }}>
              {columns.map((col) => (
                <th
                  key={col.key}
                  onClick={() => col.sortable !== false && handleSort(col.key)}
                  style={{
                    padding: '0.9rem 1.25rem',
                    fontSize: '0.78rem',
                    fontWeight: 700,
                    color: '#65756E',
                    textTransform: 'uppercase',
                    letterSpacing: '0.04em',
                    cursor: col.sortable !== false ? 'pointer' : 'default',
                    userSelect: 'none',
                    whiteSpace: 'nowrap',
                    width: col.width || 'auto',
                  }}
                >
                  <div style={{ display: 'flex', alignItems: 'center', gap: '0.35rem' }}>
                    {col.title}
                    {col.sortable !== false && sortColumn === col.key && (
                      sortDirection === 'asc' ? <ChevronUp size={14} /> : <ChevronDown size={14} />
                    )}
                  </div>
                </th>
              ))}
            </tr>
          </thead>
          <tbody>
            {loading ? (
              Array.from({ length: pageSize }).map((_, idx) => (
                <tr key={idx} style={{ borderBottom: '1px solid #F0F4F2' }}>
                  {columns.map((col, cIdx) => (
                    <td key={cIdx} style={{ padding: '1rem 1.25rem' }}>
                      <div
                        style={{
                          height: '16px',
                          background: '#F0F4F2',
                          borderRadius: '4px',
                          width: `${60 + (cIdx * 10) % 40}%`,
                          animation: 'pulse 1.5s infinite',
                        }}
                      />
                    </td>
                  ))}
                </tr>
              ))
            ) : paginatedData.length === 0 ? (
              <tr>
                <td colSpan={columns.length} style={{ padding: '3.5rem 1.5rem', textAlign: 'center' }}>
                  <div style={{ color: '#889890', fontSize: '0.92rem', fontWeight: 600 }}>
                    {emptyMessage}
                  </div>
                </td>
              </tr>
            ) : (
              paginatedData.map((item, idx) => (
                <tr
                  key={item[rowKey] || item.public_id || item.id || idx}
                  onClick={() => onRowClick && onRowClick(item)}
                  style={{
                    borderBottom: '1px solid #F0F4F2',
                    cursor: onRowClick ? 'pointer' : 'default',
                    transition: 'background 0.15s ease',
                  }}
                  className="table-row-hover"
                >
                  {columns.map((col) => (
                    <td
                      key={col.key}
                      style={{
                        padding: '0.9rem 1.25rem',
                        fontSize: '0.88rem',
                        color: '#1C2A24',
                        verticalAlign: 'middle',
                      }}
                    >
                      {col.render ? col.render(item[col.key], item) : item[col.key] ?? '-'}
                    </td>
                  ))}
                </tr>
              ))
            )}
          </tbody>
        </table>
      </div>

      {/* Pagination Footer */}
      <div
        style={{
          padding: '1rem 1.5rem',
          borderTop: '1px solid #E6ECE8',
          display: 'flex',
          flexWrap: 'wrap',
          alignItems: 'center',
          justifyContent: 'space-between',
          gap: '1rem',
          background: '#FAFBFB',
          fontSize: '0.85rem',
          color: '#65756E',
        }}
      >
        <div>
          Showing {filteredData.length > 0 ? (visiblePage - 1) * pageSize + 1 : 0} to{' '}
          {Math.min(visiblePage * pageSize, filteredData.length)} of {filteredData.length} entries
        </div>

        <div style={{ display: 'flex', alignItems: 'center', gap: '1rem' }}>
          <div style={{ display: 'flex', alignItems: 'center', gap: '0.5rem' }}>
            <span>Rows per page:</span>
            <select
              value={pageSize}
              onChange={(e) => {
                setPageSize(Number(e.target.value));
                setCurrentPage(1);
              }}
              style={{
                padding: '0.25rem 0.5rem',
                borderRadius: '6px',
                border: '1px solid #E6ECE8',
                background: '#FFFFFF',
                fontSize: '0.82rem',
                fontWeight: 600,
              }}
            >
              {[10, 20, 50, 100].map((size) => (
                <option key={size} value={size}>
                  {size}
                </option>
              ))}
            </select>
          </div>

          <div style={{ display: 'flex', alignItems: 'center', gap: '0.35rem' }}>
            <button
              aria-label="Previous page"
              disabled={visiblePage === 1}
              onClick={() => setCurrentPage(Math.max(1, visiblePage - 1))}
              style={{
                padding: '0.4rem 0.6rem',
                borderRadius: '8px',
                border: '1px solid #E6ECE8',
                background: '#FFFFFF',
                cursor: visiblePage === 1 ? 'not-allowed' : 'pointer',
                opacity: visiblePage === 1 ? 0.5 : 1,
                display: 'flex',
                alignItems: 'center',
              }}
            >
              <ChevronLeft size={16} />
            </button>
            <span style={{ fontWeight: 700, padding: '0 0.5rem' }}>
              {visiblePage} / {totalPages}
            </span>
            <button
              aria-label="Next page"
              disabled={visiblePage >= totalPages}
              onClick={() => setCurrentPage(Math.min(totalPages, visiblePage + 1))}
              style={{
                padding: '0.4rem 0.6rem',
                borderRadius: '8px',
                border: '1px solid #E6ECE8',
                background: '#FFFFFF',
                cursor: visiblePage >= totalPages ? 'not-allowed' : 'pointer',
                opacity: visiblePage >= totalPages ? 0.5 : 1,
                display: 'flex',
                alignItems: 'center',
              }}
            >
              <ChevronRight size={16} />
            </button>
          </div>
        </div>
      </div>

      <style>{`
        .table-row-hover:hover {
          background-color: #F8FAF9;
        }
        @keyframes pulse {
          0%, 100% { opacity: 1; }
          50% { opacity: 0.5; }
        }
      `}</style>
    </div>
  );
};

export default DataTable;
