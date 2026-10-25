import axios from 'axios';
import { auth, signOut } from './firebase';

const configuredApiBase = import.meta.env.VITE_API_BASE_URL?.trim();
const API_BASE = configuredApiBase || (
  typeof window !== 'undefined' && window.location.hostname === 'localhost'
    ? 'http://localhost:8000/api'
    : '/api'
);


const api = axios.create({
  baseURL: API_BASE,
  // Authentication uses Firebase bearer tokens. Sending cookies would make
  // cross-origin localhost requests credentialed, which browsers reject when
  // the development API uses Access-Control-Allow-Origin: *.
  withCredentials: false,
  headers: {
    'Content-Type': 'application/json',
  },
});

// Interceptor for session / Bearer token authentication
api.interceptors.request.use(async (config) => {
  let token = localStorage.getItem('firebase_token');
  if (auth.currentUser) {
    token = await auth.currentUser.getIdToken();
    localStorage.setItem('firebase_token', token);
  }
  if (token) {
    config.headers.Authorization = `Bearer ${token}`;
  }
  return config;
});

api.interceptors.response.use(
  (response) => response,
  async (error) => {
    const request = error.config;
    if (error.response?.status === 401 && auth.currentUser && !request?._firebaseRetry) {
      request._firebaseRetry = true;
      const refreshedToken = await auth.currentUser.getIdToken(true);
      localStorage.setItem('firebase_token', refreshedToken);
      request.headers.Authorization = `Bearer ${refreshedToken}`;
      return api(request);
    }
    if (error.response?.status === 401) {
      localStorage.removeItem('firebase_token');
      localStorage.removeItem('admin_user');
    }
    return Promise.reject(error);
  },
);

// Helper for pagination & search params extraction
const buildParams = (params = {}) => {
  const query = new URLSearchParams();
  Object.keys(params).forEach((key) => {
    if (params[key] !== undefined && params[key] !== null && params[key] !== '') {
      query.append(key, params[key]);
    }
  });
  return query.toString() ? `?${query.toString()}` : '';
};

export const authApi = {
  login: async (email, password) => {
    const res = await api.post('/accounts/admin-login/', { email, password });
    return res.data;
  },
  firebaseLogin: async (idToken) => {
    const res = await api.post('/accounts/firebase-auth/', { id_token: idToken }, {
      headers: {
        Authorization: `Bearer ${idToken}`,
      },
    });
    return res.data;
  },
  logout: async () => {
    try {
      await api.post('/accounts/admin-logout/');
    } finally {
      try {
        await signOut(auth);
      } finally {
        localStorage.removeItem('admin_token');
        localStorage.removeItem('firebase_token');
        localStorage.removeItem('admin_user');
      }
    }
  },
  getMe: async () => {
    const res = await api.get('/accounts/me/');
    return res.data;
  },
  updateMe: async (data) => {
    const res = await api.patch('/accounts/me/', data);
    return res.data;
  },
  changePassword: async (newPassword) => {
    const res = await api.post('/accounts/change-password/', { new_password: newPassword });
    return res.data;
  },
};

export const dashboardApi = {
  getOverview: async () => {
    const res = await api.get('/dashboard/overview/');
    return res.data;
  },
  getUsersStats: async () => {
    const res = await api.get('/dashboard/users/');
    return res.data;
  },
  getListingsStats: async () => {
    const res = await api.get('/dashboard/listings/');
    return res.data;
  },
  getOrdersStats: async () => {
    const res = await api.get('/dashboard/orders/');
    return res.data;
  },
  getPaymentsStats: async () => {
    const res = await api.get('/dashboard/payments/');
    return res.data;
  },
  getDiseasesStats: async () => {
    const res = await api.get('/dashboard/diseases/');
    return res.data;
  },
  getMandiRatesStats: async () => {
    const res = await api.get('/dashboard/mandi-rates/');
    return res.data;
  },
  getCommunityStats: async () => {
    const res = await api.get('/dashboard/community/');
    return res.data;
  },
  getReportsStats: async () => {
    const res = await api.get('/dashboard/reports/');
    return res.data;
  },
};

export const adminApi = {
  getUsers: async (params) => {
    const res = await api.get(`/admin/users/${buildParams(params)}`);
    return res.data;
  },
  getUserDetail: async (publicId) => {
    const res = await api.get(`/admin/users/${publicId}/`);
    return res.data;
  },
  activateUser: async (publicId) => {
    const res = await api.post(`/admin/users/${publicId}/activate/`);
    return res.data;
  },
  suspendUser: async (publicId) => {
    const res = await api.post(`/admin/users/${publicId}/suspend/`);
    return res.data;
  },
  createAdmin: async (data) => {
    const res = await api.post('/admin/users/create-admin/', data);
    return res.data;
  },
  demoteAdmin: async (publicId, newRole = 'FARMER') => {
    const res = await api.post(`/admin/users/${publicId}/demote-admin/`, { new_role: newRole });
    return res.data;
  },
  deleteAdmin: async (publicId) => {
    const res = await api.post(`/admin/users/${publicId}/delete/`);
    return res.data;
  },
  getPendingListings: async () => {
    const res = await api.get('/admin/listings/pending/');
    return res.data;
  },
  approveListing: async (publicId) => {
    const res = await api.post(`/admin/listings/${publicId}/approve/`);
    return res.data;
  },
  rejectListing: async (publicId, rejectionReason) => {
    const res = await api.post(`/admin/listings/${publicId}/reject/`, { rejection_reason: rejectionReason });
    return res.data;
  },
  getReports: async (params) => {
    const res = await api.get(`/admin/reports/${buildParams(params)}`);
    return res.data;
  },
  getReportDetail: async (publicId) => {
    const res = await api.get(`/admin/reports/${publicId}/`);
    return res.data;
  },
  reviewReport: async (publicId) => {
    const res = await api.post(`/admin/reports/${publicId}/review/`);
    return res.data;
  },
  resolveReport: async (publicId, notes) => {
    const res = await api.post(`/admin/reports/${publicId}/resolve/`, { resolution_notes: notes });
    return res.data;
  },
  rejectReport: async (publicId, notes) => {
    const res = await api.post(`/admin/reports/${publicId}/reject/`, { resolution_notes: notes });
    return res.data;
  },
  getFeedback: async (params) => {
    const res = await api.get(`/admin/feedback/${buildParams(params)}`);
    return res.data;
  },
  getFeedbackDetail: async (publicId) => {
    const res = await api.get(`/admin/feedback/${publicId}/`);
    return res.data;
  },
  resolveFeedback: async (publicId) => {
    const res = await api.post(`/admin/feedback/${publicId}/resolve/`);
    return res.data;
  },
  rejectFeedback: async (publicId) => {
    const res = await api.post(`/admin/feedback/${publicId}/reject/`);
    return res.data;
  },
  deactivatePost: async (publicId) => {
    const res = await api.post(`/admin/community/posts/${publicId}/deactivate/`);
    return res.data;
  },
  activatePost: async (publicId) => {
    const res = await api.post(`/admin/community/posts/${publicId}/activate/`);
    return res.data;
  },
  deactivateComment: async (publicId) => {
    const res = await api.post(`/admin/community/comments/${publicId}/deactivate/`);
    return res.data;
  },
  activateComment: async (publicId) => {
    const res = await api.post(`/admin/community/comments/${publicId}/activate/`);
    return res.data;
  },
  delistListing: async (publicId, reason) => {
    const res = await api.post(`/admin/listings/${publicId}/delist/`, { rejection_reason: reason });
    return res.data;
  },
  togglePriceActive: async (publicId) => {
    const res = await api.post(`/admin/market-prices/${publicId}/toggle-active/`);
    return res.data;
  },
  broadcastNotification: async (data) => {
    const res = await api.post('/admin/notifications/broadcast/', data);
    return res.data;
  },
  getAuditLogs: async (params) => {
    const res = await api.get(`/admin/audit-logs/${buildParams(params)}`);
    return res.data;
  },
};

export const farmApi = {
  getFarms: async (params) => {
    const res = await api.get(`/farms/${buildParams(params)}`);
    return res.data;
  },
  getFarmDetail: async (publicId) => {
    const res = await api.get(`/farms/${publicId}/`);
    return res.data;
  },
  createFarm: async (data) => {
    const res = await api.post('/farms/', data);
    return res.data;
  },
  updateFarm: async (publicId, data) => {
    const res = await api.patch(`/farms/${publicId}/`, data);
    return res.data;
  },
  deleteFarm: async (publicId) => {
    const res = await api.delete(`/farms/${publicId}/`);
    return res.data;
  },
};

export const cropApi = {
  getCrops: async (params) => {
    const res = await api.get(`/crops/${buildParams(params)}`);
    return res.data;
  },
  getCropDetail: async (publicId) => {
    const res = await api.get(`/crops/${publicId}/`);
    return res.data;
  },
  createCrop: async (data) => {
    const res = await api.post('/crops/', data);
    return res.data;
  },
  updateCrop: async (publicId, data) => {
    const res = await api.patch(`/crops/${publicId}/`, data);
    return res.data;
  },
  deleteCrop: async (publicId) => {
    const res = await api.delete(`/crops/${publicId}/`);
    return res.data;
  },
};

export const diseaseApi = {
  getScans: async (params) => {
    const res = await api.get(`/disease-detection/history/${buildParams(params)}`);
    return res.data;
  },
  getScanDetail: async (publicId) => {
    const res = await api.get(`/disease-detection/${publicId}/`);
    return res.data;
  },
  getDiseases: async (params) => {
    const res = await api.get(`/recommendations/diseases/${buildParams(params)}`);
    return res.data;
  },
  getDiseaseDetail: async (slug) => {
    const res = await api.get(`/recommendations/diseases/${slug}/`);
    return res.data;
  },
};

export const marketplaceApi = {
  getListings: async (params) => {
    const res = await api.get(`/marketplace/listings/${buildParams(params)}`);
    return res.data;
  },
  getListingDetail: async (publicId) => {
    const res = await api.get(`/marketplace/listings/${publicId}/`);
    return res.data;
  },
  updateListing: async (publicId, data) => {
    const res = await api.patch(`/marketplace/listings/${publicId}/`, data);
    return res.data;
  },
};

export const orderApi = {
  getOrders: async (params) => {
    const res = await api.get(`/orders/${buildParams(params)}`);
    return res.data;
  },
  getOrderDetail: async (publicId) => {
    const res = await api.get(`/orders/${publicId}/`);
    return res.data;
  },
  updateOrderStatus: async (publicId, status) => {
    const res = await api.patch(`/orders/${publicId}/`, { status });
    return res.data;
  },
};

export const paymentApi = {
  getTransactions: async (params) => {
    const res = await api.get(`/payments/${buildParams(params)}`);
    return res.data;
  },
  getTransactionDetail: async (publicId) => {
    const res = await api.get(`/payments/${publicId}/`);
    return res.data;
  },
};

export const inventoryApi = {
  getInventoryItems: async (params) => {
    const res = await api.get(`/inventory/${buildParams(params)}`);
    return res.data;
  },
  getInventoryDetail: async (publicId) => {
    const res = await api.get(`/inventory/${publicId}/`);
    return res.data;
  },
  createItem: async (data) => {
    const res = await api.post('/inventory/', data);
    return res.data;
  },
  updateInventoryItem: async (publicId, data) => {
    const res = await api.patch(`/inventory/${publicId}/`, data);
    return res.data;
  },
  deleteItem: async (publicId) => {
    const res = await api.delete(`/inventory/${publicId}/`);
    return res.data;
  },
};

export const marketPricesApi = {
  getCommodities: async (params) => {
    const res = await api.get(`/market-prices/commodities/${buildParams(params)}`);
    return res.data;
  },
  getMarkets: async (params) => {
    const res = await api.get(`/market-prices/markets/${buildParams(params)}`);
    return res.data;
  },
  getPrices: async (params) => {
    const res = await api.get(`/market-prices/${buildParams(params)}`);
    return res.data;
  },
  getPriceWatches: async (params) => {
    const res = await api.get(`/market-prices/watches/${buildParams(params)}`);
    return res.data;
  },
};

export const communityApi = {
  getPosts: async (params) => {
    const res = await api.get(`/community/posts/${buildParams(params)}`);
    return res.data;
  },
  getComments: async (params) => {
    const res = await api.get(`/community/comments/${buildParams(params)}`);
    return res.data;
  },
};

export const notificationApi = {
  getNotifications: async (params) => {
    const res = await api.get(`/notifications/${buildParams(params)}`);
    return res.data;
  },
  getPreferences: async () => {
    const res = await api.get('/notifications/preferences/');
    return res.data;
  },
};

export const ratingApi = {
  getRatings: async (params) => {
    const res = await api.get(`/feedback/ratings/${buildParams(params)}`);
    return res.data;
  },
};

export default api;
